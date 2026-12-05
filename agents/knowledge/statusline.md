# Statusline

Why the status line looks and works the way it does, what was tested, and what was tried and dropped. The script `.claude/statusline-command.sh` is the source of truth for behavior; `docs/statusline-prompt.md` is the rebuild spec. Installed copy: `~/.claude/statusline-command.sh`, registered in `.claude/settings.json` under `statusLine`.

## Current Design (2026-12-02)

`Opus • Medium • CTX 150k(38%) 54m • 51%(+19) 1h36m • 64%(+29) 2d10h`

- **Context % is tokens over the auto-compact window, not `used_percentage`.** Claude Code 2.1.334 sends `context_window_size: 1000000` and `used_percentage` against that 1M, so a 150k session showed 15% while `/context` showed 38% of 400k. `used_percentage` is also a rounded integer; scaling it by 2.5 drifts a point or more, so the script divides the exact token count instead.
- **Window resolution:** `modelSettings.<model>.autoCompactWindow`, then top-level `autoCompactWindow`, then `"auto"`/unset = 400k on 1M models (per the model-config docs), capped at `context_window_size`. Known gap: `auto` is raised past 400k in some cases (resuming a conversation already past 400k, prefixes over ~180k, scheduled tasks); the status line cannot see that and would show over 100%. Only `~/.claude/settings.json` is read, not project settings.
- **Cache TTL left** = `promptCacheTtl` minus the transcript file's age; the transcript is written on every API round trip. Computed once in bash and passed to `jq`. Colour: green 30m+, yellow 15-29m, red under 15m.
- **`statusLine.refreshInterval: 60`.** Without it the line redraws only on events (new assistant message, `/compact`, mode change, rate-limit reset, cache `expires_at`), so the TTL froze while idle. Redraws run locally: no tokens, no rate-limit quota, and they do not keep the cache warm.
- **Expiry notifications at 10m, 5m, 2m**, once each per cache window. State file `${TMPDIR}/claude-cache-ttl-<session>` holds `<transcript mtime>:<threshold>`: a new request re-arms, a skipped threshold fires only the lowest, a cold cache (0m) never notifies, so a resumed old session stays silent. Both the TTL segment and notifications require cache read + creation tokens > 0 in `current_usage`; after `/clear` it is null while the transcript mtime is fresh from the `/clear` write, which previously started a phantom countdown and notifications. Notifier: `osascript`, else `notify-send`, else `powershell.exe` balloon. Runs in the background so redraws never wait.
- **Portability:** GNU `stat -c %Y` before BSD `stat -f %m`, because on Linux `stat -f` is filesystem stats and still exits 0; the result must be numeric.

## Tested

All on 2026-12-02 against synthetic payloads plus one captured real payload.

- **Real input capture:** the installed script was briefly patched to save its stdin, confirming `context_window_size: 1000000`, `used_percentage: 15`, and the `current_usage` fields; patch removed and script restored afterwards. Do this again before trusting field assumptions after a Claude Code upgrade.
- **Context %** for 150.2k tokens: `"auto"` 38%, unset 38%, `500000` 30%, per-model `1000000` 15%, malformed settings 38%. An env var 200k case returned 75% before env support was removed.
- **TTL colours** for transcripts aged 1, 31, 50, 70 minutes with 1h TTL: 59m green, 29m yellow, 10m red, 0m red.
- **Notifications** with a fake `date`, stub notifiers on `PATH`, and the clock stepped from 15m to 0: exactly 3 calls (9m, 4m, 1m), for each of `osascript`, `notify-send`, and `powershell.exe`. One real `osascript` notification confirmed delivery on macOS. Linux and Windows paths are stub-tested only.
- **Cached-token gate** with a stub `osascript`: `current_usage: null` (post-`/clear`) and zero cache tokens give no TTL and no notification; 150k cached tokens with 5m left shows the TTL and notifies once.
- **Robustness:** `{}`, `current_usage: null`, missing transcript, `NO_COLOR=1`, past `resets_at` all exit 0 without `null` or stray separators.
- **Testing pitfalls hit:** an apostrophe in a `jq` comment ends the single-quoted bash string and blanks the line (happened twice; the broken version was briefly live). Reading stdin into `$input` requires feeding `jq` with `<<<"$input"`. Tests that move the transcript mtime start a new cache window each step and fire real notifications; use a fixed mtime and a fake clock instead.

## Removed or Not Used

- **`CTX <n>%` from `used_percentage` with an `autoCompactWindow` rescale** (pre-2026-12-02): only handled a numeric window, so `"auto"` fell back to the 1M-based 15%.
- **`CTX 19.6k(54m)/20.2k` cached/total tokens:** replaced by user choice; a healthy turn is ~99% cached, so the cached number added little.
- **`$3.42·136k·57m` session cost segment:** tried and rejected by the user. `cost.total_cost_usd` is API-equivalent, not subscription spend.
- **`CLAUDE_CODE_AUTO_COMPACT_WINDOW` support and its `k`/`M` parser:** removed as unused here. If the variable is ever set, the status line ignores it and the % is wrong.
- **`used_percentage` fallback** when token counts are missing: removed; the segment waits for the first response.
- **Duplicate TTL computation in `jq`**, the `M` and under-1000 token formats (context never reaches them), and missing-window guards (Claude Code always sends the size).
- **`prompt_cache.expires_at`** (Claude Code 2.1.251+, exact expiry): not adopted yet; would replace the transcript-mtime approximation.
- **Claude mobile app push for cache expiry:** not possible from a script. Push notifications come only from Claude during a turn with Remote Control connected, and the cache expires while idle. Third-party push (ntfy, Pushover) was offered, not built; it would send the project name off-machine.
- **Predicting 5h/7d usage per message:** not built. Subscription limit weighting is unpublished, percentages are integers, and the limit is shared with other sessions and claude.ai, so a learned $-per-% rate is coarse. Practical rule: a warm turn costs roughly the cached context at the read rate; an expired cache costs 20-40x more.
