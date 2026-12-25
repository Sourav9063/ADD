# Notifications

How to get told that Claude Code finished a turn or needs input, what Claude Code does on its own, and why the custom hook is kept but not registered. Explored 2026-12-17 on Claude Code 2.1.351, macOS, with Claude Code running in the VS Code integrated terminal. Cache-expiry alerts belong to [`statusline.md`](statusline.md).

## Current State (2026-12-17)

- **No notification hook is registered** in any `.claude/settings*.json` (user decision). Hooks there stay `PreToolUse` rtk only.
- **`.claude/notify-done.sh` is kept as an option**, not installed in `~/.claude/`. The script is the source of truth for its behavior; its header says how to register it.
- **Mobile push toggles** `inputNeededNotifEnabled` and `agentPushNotifEnabled` are on in `.claude/settings.json`.

## Built-in Behavior

Sources: code.claude.com `hooks` (Notification section), `terminal-config` (terminal bell), `remote-control` (mobile push).

- **"Away" means not typing, not window focus.** `idle_prompt` fires about 60s after Claude finishes, only if you have not typed since and no background agent runs. `permission_prompt` and elicitations fire after about 6s without typing. Claude Code never checks which window is in front.
- **The VS Code integrated terminal gets nothing by default.** Built-in desktop notifications go only to Ghostty, Kitty, and iTerm2. `preferredNotifChannel: "terminal_bell"` sends a bell character instead; VS Code renders it per its own bell settings, with no text or project name.
- **`Notification` hooks always run**, even with `preferredNotifChannel: "notifications_disabled"`; the channel changes only how Claude Code itself alerts. Hook input carries no turn duration or reply text.
- **`Stop` has no matcher**, and the hook `if` field is evaluated only on tool events (a `Stop` hook with `if` never runs). So no hook setting can express "only when unfocused"; a command must check.
- **`Stop` input** includes `last_assistant_message`; `Stop` does not fire on a user interrupt.

## Changes In 2.1.352 To 2.1.358

From the changelog, 2026-12-25; none tested here.

- **Desktop notifications show the session name and the start of the reply** (2.1.353, most claude.ai accounts). "Show previews in local notifications" in `/config` hides them. No change to terminal support is listed.
- **The VS Code extension gained `claudeCode.systemNotifications`** (2.1.354, new look only): system notifications when Claude needs you while another window is in front. It is listed as an extension feature, so it presumably does not cover the integrated terminal used here.
- **Push toggles** in `/config` no longer overwrite each other across devices, and a failed save now warns (2.1.354).

## Mobile Push

Works only while Remote Control is connected. Two toggles, no per-event configuration:

- **Push when actions required** (`inputNeededNotifEnabled`): permission prompts and questions.
- **Push when Claude decides** (`agentPushNotifEnabled`): Claude calls the `PushNotification` tool during a turn, for example when asked "notify me when the tests finish". Not guaranteed on every finished turn.
- Pushes are skipped while you type in the connected terminal. `CLAUDE_CLIENT_PRESENCE_FILE` (a marker file, kept by a screen lock/unlock listener) also skips pushes for prompts and questions.
- **Hooks cannot trigger the mobile push**; only Claude can, through the tool. `.claude/settings.ask.json` and `.claude/settings.rc.json` deny `PushNotification` and set `notifications_disabled`, so "Push when Claude decides" cannot work under them.
- A push on every finished turn would need a third-party service (ntfy, Pushover) from a `Stop` hook, sending project name and reply text off the machine. Not built.

## Options Compared

| Option | Timing | Focus-aware | Cost |
| --- | --- | --- | --- |
| `preferredNotifChannel: "terminal_bell"` | ~60s idle | No (typing) | One setting; bell only, no text |
| `Notification` hook, `matcher: "idle_prompt"`, inline `osascript` | ~60s idle | No (typing) | Settings only; generic message |
| `Stop` hook running `notify-done.sh` | Immediate | Yes, VS Code window | Script, macOS permissions |
| `notify-done.sh` plus `Notification` hook on `permission_prompt` | Immediate, plus approval waits | Partly | Most moving parts |

Recommendation given: `idle_prompt` hook if a 60s delay is acceptable; the script only for immediate, focus-aware alerts.

## `notify-done.sh` Design

- **Two events, one script:** `UserPromptSubmit` writes the start time to `${TMPDIR}/claude-turn-start-<session_id>`; `Stop` reads and deletes it, so a `Stop` with no new prompt (background-task wake) stays silent and stale durations cannot appear.
- **Turns under 30s stay silent** (`MIN_SECONDS`), so watched quick replies do not ping.
- **Focus check:** `lsappinfo` (no permission) confirms VS Code is the front app; `System Events` reads the front window title, split on the VS Code title separator (an em dash with spaces), and one part must equal the basename of `CLAUDE_PROJECT_DIR`. Reading the title needs Automation (VS Code to System Events) and Accessibility for VS Code. Without them the title is empty and any VS Code window in front suppresses the alert.
- **2s kill on the title read:** the first unpermitted `osascript` call hung about 17s on the permission prompt, then failed with error -1743. Output goes to a file, not `$( )`, because a killed process whose child keeps the pipe open would still block command substitution.
- **Notifier chain and subtitle** match the status line (`osascript`, `notify-send`, `powershell.exe`); the focus check is macOS only, so other platforms always notify.

## Tested

Stub `date`, `osascript`, and `lsappinfo` on `PATH`:

- 10s turn silent; 45s and 192s turns notify once; markdown stripped from the reply line.
- A second `Stop` without a new prompt, missing state, `{}`, and non-JSON input exit 0 silently.
- Focus: other app, another VS Code project, and a near-miss name (`ADD2`) notify; this project's window and an empty title suppress; a 10s hang returns in 2s.
- **Not tested:** real notification delivery from this script, and a real title read with permissions granted.

## Rejected

- **Hook-level focus filtering:** impossible, see Built-in Behavior.
- **Registering the hook in every settings variant:** done, then reverted by the user the same day.
- **Click a notification to open the project in VS Code:** `osascript` cannot run a click action; `terminal-notifier -execute` can but was declined. See [`statusline.md`](statusline.md#removed-or-not-used).
- **Per-terminal session matching** (iTerm2 `ITERM_SESSION_ID`, Terminal.app `tty`): not needed, the user runs Claude Code in VS Code.
