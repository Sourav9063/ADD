#!/usr/bin/env bash
# Claude Code statusline: Opus • Medium • CTX 136k(34%) 57m • 97%(+72) 1h13m • 100%(+7) 6d11h
# Model, effort, last prompt tokens (context used %) cache TTL left,
# and both rate-limit windows shown as
# "remaining(surplus vs even-burn pace) time-to-reset".
# One jq process per redraw; missing or wrongly typed fields are skipped.

input=$(cat)
now=$(date +%s)

# Cache TTL left from prompt_cache.expires_at, only while prompt_cache.warm is
# true, so a cleared or cold session shows no countdown. Bash extracts the
# fields with a regex to keep one jq process.
left=null
if [[ $input =~ \"warm\"[[:space:]]*:[[:space:]]*true ]] &&
  [[ $input =~ \"expires_at\"[[:space:]]*:[[:space:]]*([0-9]+) ]]; then
  expires=${BASH_REMATCH[1]}
  left=$((expires - now))
  ((left < 0)) && left=0
fi

# Desktop notification once per threshold (under 10m, 5m, 3m) in each cache
# window, through osascript (macOS), notify-send (Linux), or powershell.exe
# (Windows Git Bash, WSL). Every open session runs its own status line and
# warns for itself; the subtitle is the last folder of cwd. The
# per-session state file holds "<last redraw> <expires_at>:<threshold
# notified>": a new request re-arms all three, a skipped threshold fires only
# the lowest, and a cold cache stays silent.
# Awake check: while awake, refreshInterval (60s) redraws at least once a
# minute. A longer gap means the machine slept, and macOS also redraws during
# its brief dark wakes while the lid is shut; a notification sent then is
# queued and shown late, after waking. So the first redraw after a gap only
# records the time, and notifications resume on the next one.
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

if [[ $input =~ \"session_id\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]]; then
  state="${TMPDIR:-/tmp}/claude-cache-ttl-${BASH_REMATCH[1]}"
  prev='' notified=''
  { read -r prev notified <"$state"; } 2>/dev/null
  mark=''
  if [[ $left != null ]] && ((left > 0 && left < 600)); then
    if ((left < 180)); then mark=3; elif ((left < 300)); then mark=5; else mark=10; fi
  fi
  if [[ $mark ]] && [[ $prev =~ ^[0-9]+$ ]] && ((now - prev <= 150)) &&
    [[ $notified != "$expires:$mark" ]]; then
    notified="$expires:$mark"
    project=''
    [[ $input =~ \"cwd\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]] && project=$(basename "${BASH_REMATCH[1]}")
    (notify "Prompt cache expires in $((left / 60))m" "$project" >/dev/null 2>&1 &)
  fi
  echo "$now $notified" >"$state"
fi

exec jq -r --arg nc "${NO_COLOR:-}" --argjson left "$left" '
  def esc($c): if $nc == "" then "\u001b[\($c)m" else "" end;
  def cap: (.[0:1] | ascii_upcase) + (.[1:] | ascii_downcase);
  def dur: (. / 86400 | floor) as $d | (. % 86400 / 3600 | floor) as $h | (. % 3600 / 60 | floor) as $m
    | if $d > 0 then "\($d)d\($h)h" elif $h > 0 then "\($h)h\($m)m" else "\($m)m" end;

  # Context: prompt tokens of the last request (uncached input + cache writes +
  # cache reads), and used_percentage, which counts against the auto-compact
  # window like /context (Claude Code 2.1.336+).
  def ctx:
    (.current_usage? | objects
      | [.input_tokens, .cache_creation_input_tokens, .cache_read_input_tokens]
      | map(numbers) | add // 0 | select(. > 0)) as $t
    | (.used_percentage? | numbers) as $p
    # TTL colour: green at 30m+, yellow at 15-29m, red below 15m.
    | (if $left != null then
        (if $left >= 1800 then "2;32" elif $left >= 900 then "2;33" else "2;31" end) as $k
        | " " + esc($k) + ($left | dur) + esc("0")
      else "" end) as $ttl
    | "CTX \($t / 1000 | round)k(\($p | round)%)" + $ttl;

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
    (.context_window? | objects | ctx),
    (.rate_limits?.five_hour? | objects | win(18000)),
    (.rate_limits?.seven_day? | objects | win(604800))
  ] | join(" " + esc("1") + "•" + esc("0") + " ")
' <<<"$input"
