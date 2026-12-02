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
- context % = tokens / auto-compact window, rounded. This matches `/context`.
  Do not use `used_percentage`: it counts against the full
  `context_window_size` (1M on current models) and is a rounded integer.
- Auto-compact window, from `~/.claude/settings.json`:
  `modelSettings.<model id>.autoCompactWindow` if numeric, else the top-level
  `autoCompactWindow` if numeric; `"auto"` or unset means 400000 on a
  1M-window model, otherwise `context_window_size`. Cap at
  `context_window_size`.
- Cache TTL left = `promptCacheTtl` (`"5m"`, `"1h"`; default 5m when absent or
  unparsable) minus the seconds since the transcript file (`.transcript_path`)
  was last modified, clamped at 0. The transcript is written on every API
  round trip, so its mtime approximates the last cache refresh. Format like the
  5h reset (`54m`, `0m`). Omit it when the transcript cannot be stat'ed.

## Cache expiry notifications

Send a desktop notification when the cache TTL left drops under 10m, 5m, and
2m: once per threshold per cache window, message
`Prompt cache expires in <n>m`, subtitle the basename of `.cwd`.

- Keep a state file per session in `${TMPDIR:-/tmp}` holding
  `<transcript mtime>:<threshold>`. A new request changes the mtime and re-arms
  all three; a skipped threshold (e.g. after sleep) fires only the lowest.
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
  once, extracts `transcript_path` and `cwd` with a regex, computes the cache
  TTL left once, handles notifications, then `exec`s one `jq -r` program on the
  captured input with the TTL passed in. One `jq` per redraw, no network.
- Portable across macOS, Linux, and Windows Git Bash/WSL: try GNU
  `stat -c %Y` before BSD `stat -f %m` (on Linux `stat -f` means filesystem
  stats and still exits 0), and validate the result is numeric.
- Register it in `~/.claude/settings.json` as
  `"statusLine": {"type": "command", "command": "bash ~/.claude/statusline-command.sh", "refreshInterval": 60}`.
  Without `refreshInterval` the status line redraws only on events, so the TTL
  freezes and notifications never fire while idle. Redraws run locally and cost
  no tokens or rate-limit quota.
- Output exactly one line, no trailing newline noise.
- Comment the non-obvious parts only: the even-burn/surplus math, the TTL
  approximation, the notification state, and the styling rationale.

## Robustness

Any absent or non-numeric field drops just its own segment, with the
separators collapsing cleanly — never print `null`, `NaN`, or a stray `•`.
Verify with these inputs before reporting done, all of which must exit 0:

- a full payload;
- `used_percentage: 95` with `resets_at` already in the past;
- `{"model":{"id":"claude-haiku-4-5-20251001"}}` (should print just `Haiku`);
- `{}` (should print an empty line);
- a full payload with `NO_COLOR=1` (identical text, zero escapes);
- `transcript_path` pointing at a missing file (no TTL);
- `current_usage: null` (no `CTX` segment);
- 150.2k tokens on a 1M model with `autoCompactWindow` `"auto"`, unset,
  `500000`, per-model `1000000`, and a malformed settings file (38%, 38%,
  30%, 15%, 38%);
- transcripts aged 1, 31, 50, and 70 minutes with a 1h TTL (green, yellow,
  red, red `0m`).

Test notifications with a fake clock and a stub notifier on `PATH`, stepping
from 15m left to 0: exactly three calls (9m, 4m, 1m), none on a repeat run.

Show me the rendered output piped through `cat -v` so I can check the escapes.
````

## Notes

- The `{}` and missing-field cases are the ones that actually bite: `jq`'s `ascii_upcase` throws on `null`, so the model lookup needs an explicit `// ""` fallback after the `split`. Listing those inputs in the prompt is what forces the failure to surface during setup rather than in the live statusline.
- The prompt asks for a direct edit, which works whether or not `Agent` is denied. The current config denies `Agent`, so the `statusline-setup` subagent is unavailable unless `Agent` is allowed again.
