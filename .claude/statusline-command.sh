#!/usr/bin/env bash
# Claude Code statusline: Opus • Medium • CTX 19.6k(54m)/20.2k • 97%(+72) 1h13m • 100%(+7) 6d11h
# Model, effort, cached(cache TTL left)/total prompt tokens,
# and both rate-limit windows shown as
# "remaining(surplus vs even-burn pace) time-to-reset".
# One jq process per redraw; missing or wrongly typed fields are skipped.

settings="$HOME/.claude/settings.json"
[ -r "$settings" ] || settings=/dev/null

# The transcript is written on every API round trip, so its mtime stands in
# for the last cache refresh. Bash extracts the path to keep one jq process.
input=$(cat)
mtime=null transcript=
if [[ $input =~ \"transcript_path\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]]; then
  transcript=${BASH_REMATCH[1]}
  # GNU stat first: on Linux "stat -f" means filesystem stats and still exits 0.
  mtime=$(stat -c %Y "$transcript" 2>/dev/null || stat -f %m "$transcript" 2>/dev/null) || mtime=null
  [[ $mtime =~ ^[0-9]+$ ]] || mtime=null
fi

# Desktop notification once per threshold (10m, 5m, 2m) in each cache window.
# The state file holds "mtime:threshold" already notified, so each new request
# re-arms all three, and a resumed session whose cache is already cold stays
# silent. A skipped threshold (e.g. after sleep) fires only the lowest one.
# Sends through whichever notifier exists: osascript (macOS), notify-send
# (Linux), or powershell.exe (Windows Git Bash, WSL). Silent when none does.
notify() { # $1 message, $2 subtitle
  if command -v osascript >/dev/null; then
    osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "Claude Code" subtitle (item 2 of argv) sound name "Glass"' -e 'end run' "$1" "$2"
  elif command -v notify-send >/dev/null; then
    notify-send -a "Claude Code" "Claude Code${2:+ · $2}" "$1"
  elif command -v powershell.exe >/dev/null; then
    CC_MSG="$1" CC_SUB="$2" WSLENV=CC_MSG:CC_SUB powershell.exe -NoProfile -NonInteractive -Command '
      Add-Type -AssemblyName System.Windows.Forms
      $n = New-Object System.Windows.Forms.NotifyIcon
      $n.Icon = [System.Drawing.SystemIcons]::Information
      $n.Visible = $true
      $t = "Claude Code"; if ($env:CC_SUB) { $t += " - " + $env:CC_SUB }
      $n.ShowBalloonTip(10000, $t, $env:CC_MSG, "Info")
      Start-Sleep -Seconds 10; $n.Dispose()'
  fi
}

if [[ $mtime != null ]]; then
  ttl=300
  if [[ $(<"$settings") =~ \"promptCacheTtl\"[[:space:]]*:[[:space:]]*\"([0-9]+)([smh])\" ]]; then
    case ${BASH_REMATCH[2]} in s) u=1 ;; m) u=60 ;; h) u=3600 ;; esac
    ttl=$((BASH_REMATCH[1] * u))
  fi
  left=$((mtime + ttl - $(date +%s)))
  state="${TMPDIR:-/tmp}/claude-cache-ttl-$(basename "$transcript" .jsonl)"
  mark=
  if ((left > 0 && left < 120)); then mark=2
  elif ((left > 0 && left < 300)); then mark=5
  elif ((left > 0 && left < 600)); then mark=10
  fi
  if [[ -n $mark && $(cat "$state" 2>/dev/null) != "$mtime:$mark" ]]; then
    echo "$mtime:$mark" >"$state"
    project=
    [[ $input =~ \"cwd\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]] && project=$(basename "${BASH_REMATCH[1]}")
    (notify "Prompt cache expires in $((left / 60))m" "$project" >/dev/null 2>&1 &)
  fi
fi

# Settings load as raw text so malformed JSON falls back to the default TTL
# instead of blanking the line.
exec jq -r --rawfile st "$settings" --arg nc "${NO_COLOR:-}" --argjson mt "${mtime:-null}" '
  def esc($c): if $nc == "" then "\u001b[\($c)m" else "" end;
  def cap: (.[0:1] | ascii_upcase) + (.[1:] | ascii_downcase);
  def dur: (. / 86400 | floor) as $d | (. % 86400 / 3600 | floor) as $h | (. % 3600 / 60 | floor) as $m
    | if $d > 0 then "\($d)d\($h)h" elif $h > 0 then "\($h)h\($m)m" else "\($m)m" end;

  # Prompt tokens of the last request: cache reads over everything sent
  # (uncached input + cache writes + cache reads).
  def tok: if . >= 1000000 then "\(. / 100000 | round / 10)M"
    elif . >= 1000 then "\(. / 100 | round / 10)k" else "\(.)" end;
  # Cache TTL left: promptCacheTtl ("5m", "1h"; default 5m) minus time since
  # the last transcript write, coloured green at 30m+, yellow at 15-29m and
  # red below 15m. Omitted when the transcript mtime is unknown.
  def ttl:
    (($st | fromjson? | .promptCacheTtl? | strings) // "5m") as $t
    | ($t | capture("^(?<n>[0-9]+)(?<u>[smh])$")? // {n: "5", u: "m"})
    | (.n | tonumber) * ({s: 1, m: 60, h: 3600}[.u]);
  def cached:
    (.cache_read_input_tokens? | numbers // 0) as $c
    | ((.input_tokens? | numbers // 0) + (.cache_creation_input_tokens? | numbers // 0) + $c) as $t
    | select($t > 0)
    | (if $mt != null then
        ([0, ttl - (now - $mt)] | max | floor) as $s
        | (if $s >= 1800 then "2;32" elif $s >= 900 then "2;33" else "2;31" end) as $k
        | "(" + esc($k) + ($s | dur) + esc("0") + ")"
      else "" end) as $left
    | "\($c | tok)\($left)/\($t | tok)";

  # remaining% is what is left of the quota. $left * 100 / $len is the share
  # of the window still on the clock: what you would have left burning evenly.
  # Surplus is the difference; positive means ahead of budget. $left is clamped
  # to [0, $len] so a stale reset cannot push the pace outside 0-100.
  # Only the surplus is coloured, so the plain numbers are read first.
  def win($len):
    (.used_percentage? | numbers) as $u | (.resets_at? | numbers) as $r
    | ([0, ([$r - now, $len] | min)] | max | floor) as $left
    | (100 - ($u | round)) as $rem
    | ($rem - ($left * 100 / $len | round)) as $s
    | (if $s > 5 then "2;32" elif $s >= -5 then "2;33" else "2;31" end) as $c
    | "\($rem)%" + esc($c) + "(" + (if $s >= 0 then "+" else "" end) + "\($s))" + esc("0") + " " + ($left | dur);

  [ (.model?.id? | strings | ltrimstr("claude-") | split("-")[0] // "" | select(length > 0) | cap),
    (.effort?.level? | strings | select(length > 0) | cap),
    (.context_window?.current_usage? | objects | cached | "CTX " + .),
    (.rate_limits?.five_hour? | objects | win(18000)),
    (.rate_limits?.seven_day? | objects | win(604800))
  ] | join(" " + esc("1") + "•" + esc("0") + " ")
' <<<"$input"
