# Statusline

Why the status line looks and works the way it does, what was tested, and what was tried and dropped. The script `.claude/statusline-command.sh` is the source of truth for behavior; `docs/statusline-prompt.md` is the rebuild spec. Installed copy: `~/.claude/statusline-command.sh`, registered in `.claude/settings.json` under `statusLine`.

## Current Design (2026-12-06)

`Opus • Medium • CTX 150k(38%) 54m • 51%(+19) 1h36m • 64%(+29) 2d10h`

- **Context % is `used_percentage`.** Since Claude Code 2.1.336 it counts against the auto-compact window, like `/context`; `context_window_size` stays 1M. Claude Code knows the real window, so the old gaps (project settings unread, `auto` raised past 400k) are gone and the script reads no settings. Tokens still come from `current_usage`.
- **Cache TTL left** = `prompt_cache.expires_at` minus now, shown only while `prompt_cache.warm` is `true`. Computed once in bash and passed to `jq`. Colour: green 30m+, yellow 15-29m, red under 15m.
- **`statusLine.refreshInterval: 60`.** Without it the line redraws only on events (new assistant message, `/compact`, mode change, rate-limit reset, cache `expires_at`), so the TTL froze while idle. Redraws run locally: no tokens, no rate-limit quota, and they do not keep the cache warm.
- **Expiry notifications under 10m, 5m, 3m**, once each per cache window, per session (user choice 2026-12-06; was 10m, 5m, 2m, briefly a single 5m alert). Every open session runs its own status line and idle ones keep redrawing, so each open window warns for itself. Subtitle is the last folder of `cwd`; a `<project_dir> · <session id>` label was tried and rejected by the user (2026-12-06). State file `${TMPDIR}/claude-cache-ttl-<session_id>` holds `<last redraw> <expires_at>:<threshold>`: a new request moves `expires_at` and re-arms, a skipped threshold fires only the lowest, a cold cache (0m) never notifies, so a resumed old session stays silent. Both the TTL segment and notifications require `prompt_cache.warm: true`. Notifier: `osascript`, else `notify-send`, else `powershell.exe` balloon. Runs in the background so redraws never wait.
- **No notifications across sleep** (2026-12-06). macOS dark wakes every few minutes with the lid shut, Claude Code redraws then, and notifications sent then are queued and shown on wake: a burst of stale ones after a long sleep, or a warning that arrives after the cache already expired. Evidence: the last-written times of several state files matched `pmset -g log` DarkWake entries to the second. Awake, `refreshInterval: 60` redraws at least once a minute, so a gap over 150s since the last redraw means the machine slept; that redraw only records the time and notifications resume on the next. Cost: one state-file write per redraw, and the first threshold after a real wake comes up to a minute late.

## Tested

2026-12-06 rework, on Claude Code 2.1.337:

- **Real input capture:** `context_window.used_percentage: 15` for 59.9k tokens (15% of 400k; 6% of 1M), so the 2.1.336 change is live. `prompt_cache` carries `warm`, `ttl: "1h"`, and `expires_at`, which matched transcript mtime + 1h within a few seconds.
- **Rendering:** the captured payload, `NO_COLOR=1`, `warm: false`, no `prompt_cache`, `current_usage: null` with `prompt_cache: null`, `{}`, and `expires_at` 50m, 20m, 5m ahead and 10m past (green, yellow, red, red `0m`) all exit 0 with clean separators.
- **Notifications:** fixed `expires_at`, fake `date` and stub `osascript` on `PATH`, stepping 15m to 0: exactly 3 calls (9m, 4m, 1m); a new `expires_at` re-arms; `warm: false` stays silent.
- **Sleep guard (2026-12-06):** stub `date` and `osascript`; 60s redraws from 15m to 0 give 3 calls; sleeping at 40m with redraws every 4m to expiry gives none; a 3h sleep gives none; waking at 12m left gives 9m, 4m, 1m; dark wakes into the 8m range then a real wake at 3m20s give 2m, 1m; a repeated redraw at the same threshold gives one call.
- **Thresholds 10m, 5m, 3m (2026-12-06):** stub `date` and `osascript`; 60s redraws from 15m past expiry give 3 calls (`9m`, `4m`, `2m`, subtitle the last folder of `cwd`) and none on a repeat run; a second session gets its own 3; a new `expires_at` re-arms; `warm: false` stays silent. Earlier results below used 10m, 5m, 2m.
- **Not tested:** the payload right after `/clear`; the `warm` gate assumes it is `false` or absent there.

2026-12-02, against synthetic payloads plus one captured real payload (the context and TTL cases below tested the replaced design):

- **Real input capture:** the installed script was briefly patched to save its stdin, confirming `context_window_size: 1000000`, `used_percentage: 15`, and the `current_usage` fields; patch removed and script restored afterwards. Do this again before trusting field assumptions after a Claude Code upgrade.
- **Context %** for 150.2k tokens: `"auto"` 38%, unset 38%, `500000` 30%, per-model `1000000` 15%, malformed settings 38%. An env var 200k case returned 75% before env support was removed.
- **TTL colours** for transcripts aged 1, 31, 50, 70 minutes with 1h TTL: 59m green, 29m yellow, 10m red, 0m red.
- **Notifications** with a fake `date`, stub notifiers on `PATH`, and the clock stepped from 15m to 0: exactly 3 calls (9m, 4m, 1m), for each of `osascript`, `notify-send`, and `powershell.exe`. One real `osascript` notification confirmed delivery on macOS. Linux and Windows paths are stub-tested only.
- **Cached-token gate** with a stub `osascript`: `current_usage: null` (post-`/clear`) and zero cache tokens give no TTL and no notification; 150k cached tokens with 5m left shows the TTL and notifies once.
- **Robustness:** `{}`, `current_usage: null`, missing transcript, `NO_COLOR=1`, past `resets_at` all exit 0 without `null` or stray separators.
- **Testing pitfalls hit:** an apostrophe in a `jq` comment ends the single-quoted bash string and blanks the line (happened twice; the broken version was briefly live). Reading stdin into `$input` requires feeding `jq` with `<<<"$input"`. Tests that move the transcript mtime start a new cache window each step and fire real notifications; use a fixed mtime and a fake clock instead.

## Removed or Not Used

- **Tokens over a settings-resolved auto-compact window** (2026-12-02 to 2026-12-06): read `~/.claude/settings.json` for `modelSettings.<model>.autoCompactWindow`, top-level `autoCompactWindow`, else 400k. Replaced once `used_percentage` counted against the auto-compact window (2.1.336).
- **TTL from `promptCacheTtl` minus transcript mtime** (to 2026-12-06), with a cached-token gate against the post-`/clear` phantom countdown and GNU/BSD `stat` handling: replaced by `prompt_cache.expires_at` and `warm`.

- **`CTX <n>%` from `used_percentage` with an `autoCompactWindow` rescale** (pre-2026-12-02): only handled a numeric window, so `"auto"` fell back to the 1M-based 15%.
- **`CTX 19.6k(54m)/20.2k` cached/total tokens:** replaced by user choice; a healthy turn is ~99% cached, so the cached number added little.
- **`$3.42·136k·57m` session cost segment:** tried and rejected by the user. `cost.total_cost_usd` is API-equivalent, not subscription spend.
- **`CLAUDE_CODE_AUTO_COMPACT_WINDOW` support and its `k`/`M` parser:** removed as unused here. If the variable is ever set, the status line ignores it and the % is wrong.
- **`used_percentage` fallback** when token counts are missing: removed; the segment waits for the first response.
- **Duplicate TTL computation in `jq`**, the `M` and under-1000 token formats (context never reaches them), and missing-window guards (Claude Code always sends the size).
- **Claude mobile app push for cache expiry:** not possible from a script. Push notifications come only from Claude during a turn with Remote Control connected, and the cache expires while idle. Third-party push (ntfy, Pushover) was offered, not built; it would send the project name off-machine.
- **Click a notification to open the project in VS Code:** `osascript` notifications cannot run an action on click. `terminal-notifier -execute` can, but it needs a Homebrew install and has had no release since 2017; declined 2026-12-06.
- **Predicting 5h/7d usage per message:** not built. Subscription limit weighting is unpublished, percentages are integers, and the limit is shared with other sessions and claude.ai, so a learned $-per-% rate is coarse. Practical rule: a warm turn costs roughly the cached context at the read rate; an expired cache costs 20-40x more.
