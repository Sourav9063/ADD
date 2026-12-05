#!/usr/bin/env bash
# Claude Code statusline: Opus • Medium • CTX 136k(34%) 57m • 97%(+72) 1h13m • 100%(+7) 6d11h
# Model, effort, last prompt tokens (context used %) cache TTL left,
# and both rate-limit windows shown as
# "remaining(surplus vs even-burn pace) time-to-reset".
# One jq process per redraw; missing or wrongly typed fields are skipped.

settings="$HOME/.claude/settings.json"
[ -r "$settings" ] || settings=/dev/null
input=$(cat)

# Cache TTL left: promptCacheTtl (default 5m) minus the age of the transcript,
# which is written on every API round trip. Bash extracts the path with a
# regex to keep one jq process.
# Only while the session holds cached tokens: after /clear (or before the first
# response) current_usage is null, and the transcript mtime from the /clear
# write would otherwise start a phantom countdown and notifications.
cached=0
for k in cache_read_input_tokens cache_creation_input_tokens; do
  [[ $input =~ \"$k\"[[:space:]]*:[[:space:]]*([0-9]+) ]] && cached=$((cached + BASH_REMATCH[1]))
done
left=null
if ((cached > 0)) && [[ $input =~ \"transcript_path\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]]; then
  transcript=${BASH_REMATCH[1]}
  # GNU stat first: on Linux "stat -f" means filesystem stats and still exits 0.
  mtime=$(stat -c %Y "$transcript" 2>/dev/null || stat -f %m "$transcript" 2>/dev/null)
  if [[ $mtime =~ ^[0-9]+$ ]]; then
    ttl=300
    if [[ $(<"$settings") =~ \"promptCacheTtl\"[[:space:]]*:[[:space:]]*\"([0-9]+)([smh])\" ]]; then
      case ${BASH_REMATCH[2]} in s) u=1 ;; m) u=60 ;; h) u=3600 ;; esac
      ttl=$((BASH_REMATCH[1] * u))
    fi
    left=$((mtime + ttl - $(date +%s)))
    ((left < 0)) && left=0
  fi
fi

# Desktop notification once per threshold (10m, 5m, 2m) in each cache window,
# through osascript (macOS), notify-send (Linux), or powershell.exe (Windows
# Git Bash, WSL). The state file holds "mtime:threshold" already notified, so a
# new request re-arms all three, a skipped threshold fires only the lowest, and
# a cold cache stays silent.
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

if [[ $left != null ]] && ((left > 0 && left < 600)); then
  if ((left < 120)); then mark=2; elif ((left < 300)); then mark=5; else mark=10; fi
  state="${TMPDIR:-/tmp}/claude-cache-ttl-$(basename "$transcript" .jsonl)"
  if [[ $(cat "$state" 2>/dev/null) != "$mtime:$mark" ]]; then
    echo "$mtime:$mark" >"$state"
    [[ $input =~ \"cwd\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]] && project=$(basename "${BASH_REMATCH[1]}")
    (notify "Prompt cache expires in $((left / 60))m" "${project:-}" >/dev/null 2>&1 &)
  fi
fi

# Settings load as raw text so malformed JSON falls back to the default window
# instead of blanking the line.
exec jq -r --rawfile st "$settings" --arg nc "${NO_COLOR:-}" --argjson left "$left" '
  def esc($c): if $nc == "" then "\u001b[\($c)m" else "" end;
  def cap: (.[0:1] | ascii_upcase) + (.[1:] | ascii_downcase);
  def dur: (. / 86400 | floor) as $d | (. % 86400 / 3600 | floor) as $h | (. % 3600 / 60 | floor) as $m
    | if $d > 0 then "\($d)d\($h)h" elif $h > 0 then "\($h)h\($m)m" else "\($m)m" end;

  # Context: prompt tokens of the last request (uncached input + cache writes +
  # cache reads) as a share of the auto-compact window, matching /context.
  # Claude Code reports used_percentage against the full 1M window instead.
  # Window: modelSettings.<model>.autoCompactWindow, else the top-level key;
  # "auto" or unset is 400k on 1M models; capped at the model window.
  def ctx($model):
    (.current_usage? | objects
      | [.input_tokens, .cache_creation_input_tokens, .cache_read_input_tokens]
      | map(numbers) | add // 0 | select(. > 0)) as $t
    | (.context_window_size? | numbers) as $size
    | ($st | fromjson? // {}) as $cfg
    | ([$cfg.modelSettings?[$model]?.autoCompactWindow?, $cfg.autoCompactWindow?]
       | map(numbers) | first // (if $size >= 1000000 then 400000 else $size end)
       | [., $size] | min) as $win
    # TTL colour: green at 30m+, yellow at 15-29m, red below 15m.
    | (if $left != null then
        (if $left >= 1800 then "2;32" elif $left >= 900 then "2;33" else "2;31" end) as $k
        | " " + esc($k) + ($left | dur) + esc("0")
      else "" end) as $ttl
    | "CTX \($t / 1000 | round)k(\($t * 100 / $win | round)%)" + $ttl;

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
    ((.model?.id? | strings) // "") as $m | (.context_window? | objects | ctx($m)),
    (.rate_limits?.five_hour? | objects | win(18000)),
    (.rate_limits?.seven_day? | objects | win(604800))
  ] | join(" " + esc("1") + "•" + esc("0") + " ")
' <<<"$input"
