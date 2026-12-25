#!/usr/bin/env bash
# Claude Code hook: desktop notification when Claude finishes a turn.
# Not registered in any settings file (kept as an option; see
# agents/knowledge/notifications.md). To enable, install as
# ~/.claude/notify-done.sh and register "bash ~/.claude/notify-done.sh" for
# UserPromptSubmit (records the turn start) and Stop (notifies).
# Turns shorter than MIN_SECONDS stay silent, so quick replies you are watching
# do not ping. Stop does not fire on a user interrupt. Same notifier chain and
# subtitle (project folder) as statusline-command.sh. No notification while
# this project's VS Code window is in front (see focused below).
# Body: "Done in 3m12s: <first line of the last reply>".

MIN_SECONDS=30

input=$(cat)
now=$(date +%s)

# One jq call; fields joined by the unit separator, reply reduced to one line.
IFS=$'\x1f' read -r event session cwd reply < <(jq -r '[
  (.hook_event_name // ""), (.session_id // ""), (.cwd // ""),
  (.last_assistant_message // "" | strings | split("\n")
    | map(gsub("^[\\s#>*`-]+"; "") | gsub("[`*]"; "")) | map(select(length > 0))
    | first // "" | .[0:120])
] | join("\u001f")' <<<"$input" 2>/dev/null)

[[ $session ]] || exit 0
state="${TMPDIR:-/tmp}/claude-turn-start-$session"

if [[ $event == UserPromptSubmit ]]; then
  echo "$now" >"$state"
  exit 0
fi
[[ $event == Stop ]] || exit 0

start=''
{ read -r start <"$state"; } 2>/dev/null
rm -f "$state" # a later Stop with no new prompt (background task wake) stays silent
[[ $start =~ ^[0-9]+$ ]] || exit 0
took=$((now - start))
((took >= MIN_SECONDS)) || exit 0

# Focus check (macOS, VS Code terminal): stay silent while the VS Code window
# of this project is in front. The window title ("file — ADD — Visual Studio
# Code") is split on " — " and a part must equal the project folder name.
# Reading it needs Automation and Accessibility for VS Code -> System Events;
# without them the title is empty and any VS Code window in front counts as
# focused. osascript is killed after 2s so a pending permission prompt cannot
# hold up the hook.
project=$(basename "${CLAUDE_PROJECT_DIR:-${cwd:-.}}")
focused() {
  command -v lsappinfo >/dev/null || return 1
  [[ $(lsappinfo info -only name "$(lsappinfo front)" 2>/dev/null) == *'"Code"'* ]] || return 1
  # Output goes to a file, not $( ), so a killed process cannot keep a pipe open.
  local out="$state.title" title='' pid
  osascript -e 'tell application "System Events" to get name of front window of (first application process whose frontmost is true)' >"$out" 2>/dev/null &
  pid=$!
  (sleep 2; kill "$pid") >/dev/null 2>&1 &
  wait "$pid" 2>/dev/null
  { read -r title <"$out"; } 2>/dev/null
  rm -f "$out"
  [[ $title ]] || return 0
  [[ " — $title — " == *" — $project — "* ]]
}
focused && exit 0

if ((took >= 3600)); then
  dur="$((took / 3600))h$((took % 3600 / 60))m"
elif ((took >= 60)); then
  dur="$((took / 60))m$((took % 60))s"
else
  dur="${took}s"
fi
msg="Done in $dur${reply:+: $reply}"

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

(notify "$msg" "$project" >/dev/null 2>&1 &)
exit 0
