# Statusline Setup Prompt

A reusable prompt that builds the Claude Code statusline below from scratch, including cache expiry notifications. Paste it into a fresh session; it is self-contained.

```
Opus • Medium • CTX 150k(38%) 54m • 51%(+19) 1h36m • 64%(+29) 2d10h
```

## Prompt

````markdown
Set up my Claude Code statusline.

## Target output

Opus • Medium • CTX 150k(38%) 54m • 51%(+19) 1h36m • 64%(+29) 2d10h

Fields, left to right, joined by " • ":
1. Model family, capitalized — from `.model.id`: strip the leading `claude-`,
   take the segment before the next `-`, then Title Case it (`claude-opus-5` →
   `Opus`, `claude-haiku-4-5-20251001` → `Haiku`).
2. Effort level, capitalized — from `.effort.level` (`medium` → `Medium`).
3. `CTX <tokens>k(<context %>) <cache TTL left>` — see "Context and cache
   TTL" below.
4. The 5-hour rate-limit window.
5. The 7-day rate-limit window.

## Context and cache TTL

From `.context_window`:

- tokens = `current_usage.input_tokens` + `cache_creation_input_tokens` +
  `cache_read_input_tokens` (the prompt of the last request), shown as whole
  thousands: `150k`. Drop the whole segment when `current_usage` is absent,
  null, or sums to 0.
- context % = `used_percentage`, rounded. Since Claude Code 2.1.336 it counts
  against the auto-compact window, matching `/context`; `context_window_size`
  stays the full window. Do not read settings to work out the window.
- Cache TTL left = `.prompt_cache.expires_at` (Unix epoch seconds) minus now,
  clamped at 0. Format like the 5h reset (`54m`, `0m`). Omit it unless
  `.prompt_cache.warm` is `true`, so a cleared or cold session shows nothing.

## Cache expiry notifications

Send a desktop notification when the cache TTL left drops under 10m, 5m, and
3m: once per threshold per cache window, per session, message `Prompt cache expires in <n>m`,
subtitle the basename of `.cwd`. Every open session runs its own status line and warns for
itself.

- Keep a state file per `.session_id` in `${TMPDIR:-/tmp}` holding
  `<last redraw> <expires_at>:<threshold>`, rewritten on every redraw. A new
  request moves `expires_at` and re-arms all three; a skipped threshold fires
  only the lowest.
- Never notify on the first redraw after a gap over 150s since the last one:
  the machine slept, and macOS also redraws during its brief dark wakes with
  the lid shut, so a notification then is queued and shown late on waking.
  Awake, `refreshInterval: 60` guarantees a redraw at least once a minute.
- Never notify when the cache is already cold (0 left), so resuming an old
  session stays silent.
- Use whichever notifier exists: `osascript` (macOS, sound "Glass"),
  `notify-send` (Linux), `powershell.exe` with a `NotifyIcon` balloon (Windows
  Git Bash, WSL). Do nothing when none exists. Pass text as arguments or env
  vars, never interpolated into the script.
- Run the notifier in the background so the redraw never waits on it.

## Rate-limit windows

Each window renders as `<remaining>%(<surplus>) <time-to-reset>`, e.g.
`51%(+19) 1h36m`.

- remaining = `100 - round(used_percentage)`.
- Even-burn pace = the share of the window still on the clock:
  `round(seconds_left * 100 / window_length)`. That is the quota you'd have
  left if you burned evenly.
- surplus = remaining - pace, always signed (`+19`, `-12`). Positive means
  ahead of budget.
- `seconds_left` = `resets_at - now` (`resets_at` is Unix epoch seconds).
  Clamp it into `[0, window_length]` so a past-due or stale reset can't make
  the pace negative or over 100.
- Window lengths: 18000s (5h) and 604800s (7d).
- Reset time formatting:
  - 5h window: `1h36m`, or `36m` under an hour.
  - 7d window: `2d10h`, falling back to the `h`/`m` form under a day.
  - Truncate, don't round, each unit.
- No `5h` / `7d` labels — the reset durations already distinguish them.

## Styling (ANSI)

Skip all escapes when `NO_COLOR` is set to a non-empty value.

- `•` separators: bright/bold (`\e[1m`).
- Surplus, including its parentheses: dim plus a color by margin — green
  `\e[2;32m` above +5, yellow `\e[2;33m` across the near-pace band +5 to -5
  inclusive, red `\e[2;31m` below -5. Always show the sign and the value,
  negatives included (`(-2)`, `(-27)`).
- Cache TTL left: the same dim colors by time left — green at 30m and above,
  yellow 15–29m, red under 15m.
- Everything else — model, effort, `CTX`, tokens, the percentages, the reset
  durations — unstyled default terminal text.

Only the separators, the surplus, and the cache TTL carry styling; the plain
numbers should be what the eye reads first.

## Implementation

- A single `bash` script at `~/.claude/statusline-command.sh`. Bash reads stdin
  once, extracts `prompt_cache.warm`, `prompt_cache.expires_at`, `session_id`
  and `cwd` with a regex, computes the cache TTL left once, handles
  notifications, then `exec`s one `jq -r` program on the captured input with
  the TTL passed in. One `jq` per redraw, no network, no settings or
  transcript reads.
- Portable across macOS, Linux, and Windows Git Bash/WSL.
- Register it in `~/.claude/settings.json` as
  `"statusLine": {"type": "command", "command": "bash ~/.claude/statusline-command.sh", "refreshInterval": 60}`.
  Without `refreshInterval` the status line redraws only on events, so the TTL
  freezes and notifications never fire while idle. Redraws run locally and cost
  no tokens or rate-limit quota.
- Output exactly one line, no trailing newline noise.
- Comment the non-obvious parts only: the even-burn/surplus math, the TTL
  source, the notification state, and the styling rationale.

## Robustness

Any absent or non-numeric field drops just its own segment, with the
separators collapsing cleanly — never print `null`, `NaN`, or a stray `•`.
Verify with these inputs before reporting done, all of which must exit 0:

- a full payload;
- `used_percentage: 95` with `resets_at` already in the past;
- `{"model":{"id":"claude-haiku-4-5-20251001"}}` (should print just `Haiku`);
- `{}` (should print an empty line);
- a full payload with `NO_COLOR=1` (identical text, zero escapes);
- `prompt_cache.warm: false`, and no `prompt_cache` (no TTL);
- `current_usage: null` (no `CTX` segment);
- `expires_at` 50, 20, and 5 minutes ahead and 10 minutes past (green, yellow,
  red, red `0m`).

Test notifications with a fixed `expires_at`, a fake clock, and a stub
notifier on `PATH`, stepping from 15m left to 0 every 60s: exactly three calls (9m,
4m, 2m), none on a repeat run. Then simulate sleep: redraws every 4 minutes from
40m left to expiry, and a 3h gap, must give no calls; waking with 12m left must
give 9m, 4m, 2m.

Show me the rendered output piped through `cat -v` so I can check the escapes.
````

## Notes

- The `{}` and missing-field cases are the ones that actually bite: `jq`'s `ascii_upcase` throws on `null`, so the model lookup needs an explicit `// ""` fallback after the `split`. Listing those inputs in the prompt is what forces the failure to surface during setup rather than in the live statusline.
- The prompt asks for a direct edit, which works whether or not `Agent` is denied. The current config denies `Agent`, so the `statusline-setup` subagent is unavailable unless `Agent` is allowed again.
