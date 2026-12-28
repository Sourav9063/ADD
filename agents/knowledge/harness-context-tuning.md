# Harness Context Tuning

What Claude Code settings cost in context prefix tokens, and which levers matter. Verified 2026-09-08 against Claude Code 2.1.263 on Opus 5 in this repository. Rechecked 2026-09-23 on 2.1.280 and Opus 5.5; see [2026-09-23 Recheck](#2026-09-23-recheck), which overrides anything older where they disagree. Config decisions changed 2026-09-26; see [2026-09-26 Config Update](#2026-09-26-config-update). Settings rechecked against the changelog through 2.1.296 on 2026-10-10; see [2026-10-10 Changelog Review](#2026-10-10-changelog-review). Rechecked through 2.1.300 on 2026-10-15; see [2026-10-15 Changelog Review](#2026-10-15-changelog-review). Rechecked through 2.1.327 on 2026-11-18; see [2026-11-18 Changelog Review](#2026-11-18-changelog-review). Rechecked through 2.1.337 on 2026-12-06; see [2026-12-06 Changelog Review](#2026-12-06-changelog-review). Rechecked through 2.1.350 on 2026-12-17; see [2026-12-17 Changelog Review](#2026-12-17-changelog-review). Rechecked through 2.1.358 on 2026-12-25; see [2026-12-25 Changelog Review](#2026-12-25-changelog-review).

Supersedes two earlier passes. See [Superseded Findings](#superseded-findings) before trusting any older number.

## Measure Interactively Or Not At All

Run `/context` in a real interactive session. Take the reported total and subtract the `Messages` row. That is the prefix.

Do not measure with `claude -p`. Print mode loads a much smaller tool set, about 3k versus 21k interactively. Settings that suppress tool schemas therefore read as zero in print mode when they are in fact the largest levers. Two full sweeps were wasted on this.

Other rules:

- **Pin the model.** Deltas are not model independent. One setting measured 2,947 tokens on Haiku and 693 on Opus. Never compare arms measured on different models.
- **`--settings` merges, it does not replace.** Array values such as `permissions.deny` union with project and user settings. Passing a shorter list cannot remove a deny rule, so any "cost of allowing X" measured that way measures nothing. `--restricted` drops project and local settings files, but it also strips project context, which changes what is being measured.
- **Verify additivity.** Measure A, B, then A+B. If the combined delta does not match the sum, the levers interact.
- The `/context` category rows do not always sum to the reported total.

## Measured Baseline

Interactive, Opus 5, this repository.

| Configuration | Prefix |
| --- | --- |
| Stock, nothing configured | ~27.6k |
| Final config | ~8.3k |
| Saved against stock | ~19.3k (70%) |

By category:

| Category | Stock | Final |
| --- | --- | --- |
| System tools | 21k | 2.8k |
| System prompt | 3k | 2.7k |
| Skills | 3.2k | 2.3k |
| Memory files | 0.4k | 0.4k |

**18.2k of the 19.3k saving is the tool row.** Everything else is rounding.

Intermediate readings, useful for attribution:

| Config | Prefix | Tools |
| --- | --- | --- |
| Deny list cut to one entry | 10.6k | 5.1k |
| Deny list restored, plus `Agent` | 8.9k | 3.2k |
| Plus `ListAgents` | 8.3k | 2.8k |

An earlier tuned reading showed 1.3k of memory against 0.4k everywhere else. That reading is the outlier and is not used. All arms above match on the memory row and are directly comparable.

## The Dominant Lever Is Feature Flags

Stock Claude Code ships tool schemas for every feature. Disabling a feature removes its schemas.

These flags account for nearly all of the 18k:

- `disableArtifact`
- `disableWorkflows`
- `disableAgentView`
- `disableRemoteControl`
- `disableClaudeAiConnectors`, plus MCP deny rules

The stock `/context` confirms what they suppress: MCP Drive tools, `artifact-capabilities`, `artifact-design`, `artifact-diagramming`, and `design`.

**Attribution across these individual flags is unmeasured.** Splitting the 18k requires one interactive probe per flag, which cannot be automated from a tool call. Do not quote per flag numbers until that work is done.

## Smaller Levers

These were measured in print mode, so treat them as a lower bound and as ordering hints only. They are marginal next to the feature flags.

| Lever | Haiku | Opus |
| --- | --- | --- |
| `autoMemoryEnabled: false` | 2,947 | 693 |
| `includeGitInstructions: false` | 1,738 | 402 |
| `disableBundledSkills: true` | 1,432 | 2,003 |

`disableBundledSkills` saves about 100 tokens, not 2k. The `Skills` row is carved out of the tool total, so hiding skills moves tokens back into `System tools`. See [2026-09-23 Recheck](#2026-09-23-recheck).

## Deny Rules Are Worth Real Tokens Interactively

Measured interactively. Cutting the deny list to one entry raised the prefix from 9.4k to 10.6k and the tool row from 3k to 5.1k. Restoring 11 entries plus `Agent` pulled the tool row back to 3.2k. Adding `ListAgents` took it to 2.8k, worth about 400.

Print mode scored every one of those removals at zero. `--restricted` on Opus put a 15 entry list at 2,540, closer but still an understatement. Trust only interactive figures.

`Agent` and `ListAgents` are worth denying together. Denying `Agent` alone leaves `ListAgents` loading a catalog of agents that can no longer be spawned.

Finer per entry attribution is unmeasured and needs one restart per probe.

Denying a bare tool name removes its definition only when that tool would otherwise load, so value concentrates in a few entries. A scoped rule such as `Read(./secrets/**)` blocks use and saves nothing.

Do not deny `ToolSearch` or `TaskStop`. The first loads deferred tools; the second stops background Bash. `TaskOutput` was removed in 2.1.277.

## Confirmed Non-Levers

Measured at zero in every arm, print and interactive.

- **UI and session keys**: `theme` (all values), `tui`, `editorMode`, `statusLine`, `preferredNotifChannel`, `awaySummaryEnabled`, `autoCompactEnabled`, `spinnerTipsEnabled`, `showTurnDuration`, `emojiCompletionEnabled`, `promptSuggestionEnabled`, `terminalProgressBarEnabled`.
- **`effortLevel` and `modelSettings`**: `high` costs nothing extra to send. Tune on reasoning depth alone. A top level `effortLevel` is not redundant with a per model entry; it is the fallback for other models.
- **`env` vars, `model`, `permissions.defaultMode`, `hooks`.** Hooks are free in the prefix. The rtk hook saves Bash output tokens, which is a separate axis not measured here.

Two zeros depend on account state rather than the setting:

- `syncClaudeAiSkills` was zero because no synced skill directory existed. By 2026-09-23 the account synced 12 `anthropic-skills:*` skills. The key is ignored in project `.claude/settings.json`; it works only from `~/.claude/settings.json` or `.claude/settings.local.json`.
- `disableClaudeAiConnectors` reads zero in print mode only. Interactively it removes MCP tool schemas and is part of the 18k.

Invalid values fail silently for free-form keys. `"theme": "totally-bogus-theme-xyz"` is accepted with no error. Keys with a closed enum are rejected when Claude Code edits the file: `disableDeepLinkRegistration`, `disableAutoMode`, and `disableBypassPermissionsMode` take the string `"disable"`, not `true`.

## 2026-09-23 Recheck

Claude Code 2.1.280, Opus 5.5, interactive `/context`. 2.1.280 added no new settings keys over 2.1.278.

| Config | Where | Total |
| --- | --- | --- |
| No settings anywhere | `judi-dashboard` | ~25k |
| Only deny `ScheduleWakeup` and `autoMemoryEnabled: false` | this repository | ~23.6k |
| Full config, `Agent` denied, git instructions off | `judi-dashboard` | ~6.8k |
| Current config: full, `Agent` allowed, git instructions on | this repository | ~9.2k |

The stripped config was a mistake driven by print mode. It kept only the two items print mode ranked highest and removed the feature flags and deny entries print mode scored at zero. The prefix returned to near stock. The rule in [Measure Interactively Or Not At All](#measure-interactively-or-not-at-all) held again.

Current config decisions:

- **`Agent` is allowed.** Subagents keep search and exploration out of the main context, which outweighs the ~2k up front cost. `ListAgents` stays denied.
- **`includeGitInstructions` is on.** It is optional. It encodes commit and PR safety rules the model mostly follows anyway, for about 0.2k.
- **`skillOverrides` turns off only `loop` and `schedule`**, which fail against the denied scheduling tools. Hiding other skills is not worth the lines.
- **Synced claude.ai skills stay listed.** Removing them needs `syncClaudeAiSkills: false` in user or local settings.

### Hiding Skills Saves Almost Nothing

The `/context` `Skills` row is an estimate subtracted from the tool total. Hiding skills moves tokens between rows and barely changes the total.

- Seven synced skills set `"off"` interactively: `Skills` 5.3k to 3.6k, `System tools` 1.1k to 2.8k, total 9.2k to 9.1k.
- All bundled skills hidden in print mode, by `skillOverrides` or `disableBundledSkills`: total 5.1k to 5.0k.

`skillOverrides` does accept synced names such as `anthropic-skills:docx`. Use it to keep the model from invoking a skill, not to save tokens. Only denying the `Skill` tool removed real tokens (~0.7k), and that also disables project skills.

### Print Mode Probes, Ranking Only

`claude -p --setting-sources project "/context"` loads only the project file and reports a separate `System tools (deferred)` row. Settings in `~/.claude/settings.json` otherwise union into the deny list and mask per entry deltas. Print mode still omits interactive features, so read these as ordering hints: deny `ScheduleWakeup` ~1.7k, deny `Agent` ~1.1k, deny `ReportFindings` ~0.8k, `autoMemoryEnabled: false` ~0.7k, `disableClaudeAiConnectors` ~0.6k, deny `ListAgents` ~0.4k, `includeGitInstructions: false` ~0.2k. Everything else read zero, including feature flags that are worth thousands interactively.

## 2026-09-26 Config Update

`.claude/settings.json` is now a complete, standalone file meant to be copied to `~/.claude/settings.json`. Scopes were checked against the settings reference; token effects were **not re-measured**. Run interactive `/context` after installing it.

### Scope Traps

These keys do nothing in project `.claude/settings.json`. They take effect only from user settings, or local where noted:

- `syncClaudeAiSkills`, `syncClaudeAiPlugins`: user or local.
- `feedbackDrafts`, `askUserQuestionTimeout`, `vimInsertModeRemaps`: user only.
- `permissions.defaultMode: "auto"`: ignored in project and local files.
- `effortLevel` in user settings is legacy: Opus 5.5 ignores it and reads `modelSettings["claude-opus-5-5"]`. Keep both. The top-level key covers older models.

### Changes Superseding the 2026-09-23 Decisions

- **Synced claude.ai skills and plugins are off** via `syncClaudeAiSkills` and `syncClaudeAiPlugins`. Per [Hiding Skills Saves Almost Nothing](#hiding-skills-saves-almost-nothing), expect little prefix saving. The point is keeping them from triggering.
- **`skillOverrides` hides more.** `dataviz`, `claude-api`, `keybindings-help`, and `fewer-permission-prompts` are `"off"`. `code-review`, `simplify`, `security-review`, `run`, and `init` are `"user-invocable-only"`, so they stay typable. This controls invocation, not tokens.
- **`feedbackDrafts: "off"`** removes the `SendFeedback` tool, but only from user settings. `SendFeedback` is also denied so the project file works alone. It is a tool-row lever, unmeasured.
- **Deny `EnterWorktree` and `ExitWorktree`.** Agent view and background sessions are off, so worktrees go unused. These are deferred tools, so only their names load. The main value is preventing unexpected worktree switches.
- **`disableArtifact` became `enableArtifact: false`.** The old key is deprecated.
- **Deny `Read(**/.env)` and `Read(**/.env.*)`.** This is for secret safety, not tokens. Scoped rules save nothing.
- **`disableRemoteControl` stays unset.** Remote Control is in use, so its schemas are accepted as a cost. `inputNeededNotifEnabled` and `agentPushNotifEnabled` are on.
- **Subagents and fallback run on Sonnet 5.5.** `CLAUDE_CODE_SUBAGENT_MODEL` plus `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` (v2.1.257+) pin every subagent, including Explore and Plan, to save Opus budget. `fallbackModel` is `claude-sonnet-5-5`. `modelSettings["claude-sonnet-5-5"].effortLevel: "high"` is unverified for subagents: the docs say subagents inherit session effort unless agent frontmatter sets `effort`. Check with a subagent before relying on it.

### Per-Turn Levers

These keys shrink conversation growth, not the prefix. That growth dominates in long sessions; see [Subscription Priorities](#subscription-priorities).

- `bashOutputMaxChars: 8000`: default 30000. Overflow is saved to a file. This stacks with the rtk hook.
- `respondToBashCommands: false`: `!` output enters context without a model reply.
- `showClearContextOnPlanAccept: true`: offers a fresh context when approving a plan.
- `promptCacheTtl: "1h"`: fewer cache misses across breaks, at a higher write price. This is cost, not tokens.

## 2026-10-10 Changelog Review

Claude Code 2.1.296. Checked against the changelog from 2.1.281 and the settings and env var references; no token effects were measured.

- **`autoCompactWindow` was unset by user choice** (superseded 2026-11-18: now 500000). Opus 5.5, Sonnet 5.5 (2.1.284), and Haiku 5.5 (2.1.293) default to 1M windows, so compaction now runs near 1M and per-turn cost grows with it; see [Subscription Priorities](#subscription-priorities). To cap again, set `autoCompactWindow` (100000 to 1000000), run `/autocompact` (saves to `modelSettings.<model>.autoCompactWindow` from 2.1.288, which wins over the top-level key), or set `CLAUDE_CODE_DISABLE_1M_CONTEXT=1`.
- **Status line `used_percentage` is relative to `context_window_size`,** which is 1M on these models. Rescale only when a compact cap is set. (Superseded 2026-12-02: the status line computes context % from tokens over the auto-compact window; see [`statusline.md`](statusline.md).)
- **`permissions.defaultMode: "auto"` is now the interactive default** (2.1.284). Keep it explicit so the config does not depend on that default.
- **`subagentPromptCacheTtl` stays unset.** It covers subagents, compaction, and helper requests. Subagents are short-lived, so a 1h write rarely pays back.
- **`skillListingBudgetFraction` defaults to 1% of the context window,** so a 1M window allows a 10k skill listing where 200k allowed 2k. The listing costs only what the skills need; unmeasured whether it grew.
- **`CLAUDE_CODE_WORKFLOW_SUBAGENT_MODEL` (2.1.296) is not set.** `disableWorkflows` is on, and `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` already covers workflow agents.
- **The `.claude/settings.ask.json` and `.claude/settings.rc.json` variants** now use `enableArtifact: false` in place of the deprecated `disableArtifact`, and `.claude/settings.rc.json` targets `claude-opus-5-5`.

## 2026-10-15 Changelog Review

Claude Code 2.1.300. Checked against the changelog from 2.1.291; no token effects were measured.

- **`idleCompaction`** (2.1.299, default `true`; set explicitly until the 2026-11-18 defaults cleanup; turned off 2026-12-06, see [2026-12-06 Changelog Review](#2026-12-06-changelog-review)). A conversation over 200K left idle about 54 minutes is compacted before the 1h prompt cache expires, so the next message reads a summary instead of re-writing the full context. It pairs with `promptCacheTtl: "1h"` and the uncapped 1M window. `CLAUDE_CODE_IDLE_COMPACT_MIN_TOKENS` changes the 200K minimum; unset. Added to the variants 2026-11-18.
- **The rtk hook keeps the default `onFailure`** (2.1.295). `onFailure: "block"` would block every Bash call when `rtk` is missing or fails. From 2.1.300, hook `updatedInput` is validated like model input; the rtk rewrite only changes `command`, so it is unaffected.
- **Subagent effort can now be set per call.** The Agent tool takes an `effort` parameter (2.1.292), and subagent frontmatter takes `autoCompactWindow` (2.1.296). Whether `modelSettings["claude-sonnet-5-5"].effortLevel` applies to subagents without either is still unverified.
- **`CLAUDE_CODE_DISABLE_FILE_MENTIONS` stays unset** (2.1.299). It sends `@` mention paths instead of contents, so the model spends an extra Read turn to get the same tokens.
- **No change needed for:** MCP allow-rule narrowing (2.1.299; no MCP rules here, connectors off), gzip request bodies (2.1.300; default on), and Haiku 5.5 as the default Haiku (2.1.293; already in `modelSettings`).

## 2026-11-18 Changelog Review

Claude Code 2.1.327. Checked against the changelog from 2.1.301 and the settings reference; no token effects were measured. Proposal and rejected options: `WIP/claude-settings-proposal-2026-11.md`.

- **`attribution: false`** replaced `attribution.commit`/`pr: ""` and the deprecated `includeCoAuthoredBy` in all three files. Empty strings left `attribution.sessionUrl` on, so a `Claude-Session:` trailer was still requested. Superseded in `.claude/settings.json` by the `/config` pass below.
- **No `$schema`.** The SchemaStore schema is community-maintained and lags the CLI: it rejects `attribution: false` and valid deny names such as `ScheduleWakeup` and `ListAgents`. Validate against the settings reference and `claude doctor` instead.
- **`CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES=1`** (2.1.323) was added, removed with subagents, then restored; see the `Agent` entry below.
- **`skillOverrides["plugin-authoring"]: "off"`**: the bundled mod-authoring skill is irrelevant here.
- **Variants** now set `idleCompaction: true`, closing the 2026-10-15 gap.
- **Subagent effort:** since 2.1.317, a subagent on a different model uses that model's saved effort, so `modelSettings["claude-sonnet-5-5"].effortLevel` should now apply to the Sonnet-pinned subagents. Still confirm once with a subagent.
- **User-scope traps found:** `autoMode` is user-or-managed scope and, without `"$defaults"`, replaces built-in classifier entries. A project-specific `autoMode.environment` in `~/.claude/settings.json` misdescribed every other repository; this file sets none, so copying it over removes the block. A per-model `effortLevel` in the user file is overridden by this project file only inside this repository.
- **Rejected:** `blockWritesOutsideWorkingDirectories` (also refuses edits to `.claude/settings*.json`, which this repository edits), `denyInsteadOfPrompting` (drops actions answerable through Remote Control; use per run via `--settings` for unattended jobs).
- **`autoCompactWindow: 500000`** (user decision, supersedes the 2026-10-10 "unset" choice; superseded 2026-12-02 by `"auto"`, see [2026-12-06 Changelog Review](#2026-12-06-changelog-review)): compaction runs at 500k instead of near 1M, halving the worst-case per-turn cache read. A `modelSettings.<model>.autoCompactWindow` saved by `/autocompact` would override it for that model. The status line reads this key; see [`statusline.md`](statusline.md).
- **Haiku 5.5 effort lowered to `high`** from `xhigh`.
- **Subagents removed in favour of named sessions** (user decision; workflow in `docs/claude/Agents_Team.md`). `Agent` is denied, which supersedes the 2026-09-23 "`Agent` is allowed" decision. Per-role model and effort come from `--model` and `--effort` at launch. `SendMessage` and `ListAgents` are no longer denied in `.claude/settings.json` or either variant, because cross-session messaging needs both. The old advice to deny `Agent` and `ListAgents` together no longer applies. Allowing `ListAgents` costs roughly 0.4k, unmeasured. `.claude/settings.subagents.json` keeps the subagent setup. `isolatePeerMachines: true` in all three files makes Claude ask before a message leaves this machine.
- **Only `Agent` is denied; the subagent env vars are back** (later 2026-11-18). `Agent` is the sole agent-related deny entry in `.claude/settings.json`, and denying it saves about 1.1k prefix tokens. `CLAUDE_CODE_SUBAGENT_MODEL`, `CLAUDE_CODE_SUBAGENT_MODEL_FORCE`, and `CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES` are restored, matching `.claude/settings.subagents.json`. They are kept so re-enabling subagents takes one step: remove `Agent` from the deny list. Env vars cost no prefix tokens (see [Confirmed Non-Levers](#confirmed-non-levers)).
- **Behavior notes:** 2.1.317 removed the Read tool's unchanged-file stub, so re-reads cost full tokens. 2.1.322 trims background-command notifications over 1,000 characters.

### `/config` Pass

Later on 2026-11-18, `/config` rewrote `.claude/settings.json`. Scopes come from the settings reference; no token effects were measured. The variants were not updated.

- **`attribution` is an object again:** `commit: ""`, `pr: ""`, `sessionUrl: false`. This is how `/config` writes it, and the explicit `sessionUrl: false` closes the trailer gap that `attribution: false` was added for.
- **`pluginConfigs`** (user or managed) stores plugin dialog answers: `cc-plugin-agents-md` reads `claude-md-or-agents-md`. The `cc-plugin-easel` entry (`autoCharts: false`) was dropped, so easel runs on its own defaults.
- **`switchModelsOnFlag: false`** (any file): when a safety classifier flags a request, Claude Code pauses so you can pick between switching to the fallback model and editing the prompt. Unset, it switches automatically.
- **`autoContinueAtUsageLimit: false`** (user or managed): the session does not wait out a claude.ai usage limit and resume on its own.
- **`precomputeCompactionEnabled: false`** (user decision, after briefly trying `true`): not in the settings reference, so its behavior and default are unverified. Its reported purpose is to prepare the compaction summary in the background, so compaction at the `autoCompactWindow` cap causes no visible pause; off, compaction may pause when it triggers. Idle compaction around the 1h mark comes from `idleCompaction` (default `true`), not from this key; `DISABLE_AUTO_COMPACT` turns both off.
- `autoCompactWindow` and `isolatePeerMachines` only moved.

### Defaults Removed

`.claude/settings.json` no longer sets keys whose value equals the documented default in the settings reference. Removed: `dialogExpiry: "5m"`, `autoCompactEnabled: true`, `idleCompaction: true`, `preferredNotifChannel: "auto"`, and `crossSessionInbound: "accept"` (added by `/config`).

- **`crossSessionInbound` unset** means Claude Code decides per message by permission-mode class. A prompting session (auto, `acceptEdits`, `dontAsk`) delivers everything except messages from a session that bypasses permissions, which it holds for approval. Every session here runs auto, so named-session messaging works without the key, and messages from bypass sessions keep the approval step. A `-p` worker that must take messages unattended needs `crossSessionInbound: "accept"` in its `--settings`.
- **`dialogExpiry`** defaults to five minutes: how long Remote Control or an SDK host has to answer a forwarded dialog, and how long a held cross-session message waits for approval.
- **Kept although close to a default:** `permissions.defaultMode: "auto"`. The reference lists its default as unset; auto is only the interactive default (2.1.284), so the key stays explicit.
- The variants still set `idleCompaction: true`; they were not cleaned up. Superseded 2026-12-06: every file sets `idleCompaction: false`.

## 2026-12-02 Status Line

Status line design, tests, and rejected options moved to [`statusline.md`](statusline.md). Token-relevant facts: `statusLine.refreshInterval` costs no tokens or rate-limit quota, and on 2.1.334 `used_percentage` counted against the full 1M window, not the 400k `auto` compaction window (fixed in 2.1.336; see [2026-12-06 Changelog Review](#2026-12-06-changelog-review)).

## 2026-12-06 Changelog Review

Claude Code 2.1.337. Checked against the changelog from 2.1.328; no token effects were measured.

- **`CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1`** added to `.claude/settings.ask.json` and `.claude/settings.rc.json`. They set `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, which until 2.1.337 also suppressed terminal titles; titles now return there, each costing a model request. `.claude/settings.json` and `.claude/settings.subagents.json` do not set nonessential traffic off and already generated titles, so they are unchanged.
- **`autoCompactWindow: "auto"`** in `.claude/settings.json` (set 2026-12-02 with the status line work) supersedes the 2026-11-18 `500000`. Since 2.1.334, `auto` is near 400K on current 1M models. `.claude/settings.subagents.json` still sets `500000`.
- **Status line `used_percentage`** counts against the auto-compact window since 2.1.336, like `/context`; `context_window_size` stays the full window. The status line now uses it and no longer reads settings; see [`statusline.md`](statusline.md).
- **`idleCompaction: false`** in `.claude/settings.json` and all three variants (user decision; supersedes the 2026-10-15 adoption, the 2026-11-18 variant entry, and the defaults cleanup for this key). An idle session over 200K is no longer summarized before the 1h prompt cache expires, so the next message after a long idle re-writes the full context at cache-write price instead of reading a summary. 2.1.332 had fixed idle compaction being skipped for subscribers well under their weekly limit.
- **Fix that makes an existing key work as documented:** project `autoCompactWindow` was ignored by sessions from a pre-warmed process (fixed 2.1.329).
- **Behavior note:** from 2.1.333, compaction no longer re-attaches uploaded files, downloads, or saved tool results; Claude re-reads them on demand.
- **Optional, not adopted:** `PreSkillShellCommand` (2.1.332) and `Interrupt` (2.1.335) hook events; the `/plugin` "Example prompts" switch (2.1.333); `CLAUDE_CODE_DISABLE_UNCHECKED_ACTIONS_ERROR=1` (2.1.337), relevant only to `claude -p` workers in auto mode, which now exit 1 when auto mode could not check an action.
- **Not relevant here:** Bedrock, Foundry, Agent Platform, Admin Console, mods, self-hosted runner, SDK, cloud, and proxy keys (`BASH_DEFAULT_BACKGROUND_TIMEOUT_MS`, `CLAUDE_CODE_DISABLE_RESPONSE_COMPRESSION`, `allowedAdminConsoleOrgUUIDs`, `CLAUDE_CODE_SIMPLE_SYSTEM_PROMPT`), `mcp_tool` hook `onFailure` (MCP denied), skill `background: false`, and progress-summary cost changes (summaries disabled).

## 2026-12-17 Changelog Review

Claude Code 2.1.350. Checked against the changelog from 2.1.338 (no entry found) through 2.1.350; no settings changed and no token effects were measured.

- **Built-in Claude Platform docs plugin** (2.1.349) loads in `.claude/settings.json` sessions even though `skillOverrides` turns `claude-api` off. Its MCP server adds deferred tools and server instructions to the prefix. Not measured and not disabled.
- **`promptCacheTtl: "1h"`** now also sets the TTL for `/btw` after a break (2.1.339); before, `subagentPromptCacheTtl` did. No change needed.
- **`disableRemoteControl`** (2.1.339): read differently; to re-enable Remote Control where it is off, remove `disableRemoteControl: true`. Remote Control now asks in the terminal before turning on by default. Only `.claude/settings.ask.json` and `.claude/settings.rc.json` set the key. Unverified whether those variants behave as before.
- **Numeric env vars** (2.1.339): a `k` suffix means thousands, and duration strings like `60s` are ignored. Env values here are flags and model names, so nothing is affected.
- **Auto mode** (`defaultMode` in every file):
  - It asks instead of refusing when its check cannot run (2.1.339).
  - It ignores approvals from hooks in skills, commands, and agents (2.1.345).
  - It checks Claude's edits to scripts that `PreToolUse` and `PermissionRequest` hooks run (2.1.346). `rtk hook claude` lives outside the repository.
  - `git status`, `diff`, and `log` outside the repository ask first (2.1.349).
- **Bash rules and `xargs`** (2.1.347): allow rules such as `Bash(rm *)` no longer cover commands run through `xargs`. The `ask` variant uses ask rules (`Bash(rm *)`, `Bash(mv *)`, and others). Unverified whether they now catch the `xargs` form. Related: accept-edits mode asks before every `mv` (2.1.340), and `rm` of home, the whole disk, or a top-level system folder is always refused (2.1.347).
- **`CLAUDE_CONFIG_DIR`** (2.1.347): when set, `~/.claude` instructions no longer load. It is unset here; setting it would drop the user `CLAUDE.md` and `RTK.md`.
- **`MEMORY.md` is no longer treated as strict instructions** (2.1.348); strict rules belong in `CLAUDE.md`. Assumed to cover only Claude Code's auto memory, which `autoMemoryEnabled: false` turns off; unverified. The harness does not load `agents/MEMORY.md`; the `project-memory` skill reads it.
- **Subagent concurrency default rose from 20 to 64** (2.1.349). `Agent` is denied, so this only matters in `.claude/settings.subagents.json`.
- **Renamed:** `/release-notes` is now `/changelog` (2.1.345). Nothing in the repository references it.
- **Optional, not adopted:**
  - `attachments` in `UserPromptSubmit` hook input (2.1.348).
  - `/code-review --include-nits`, since minor findings are hidden by default on some models (2.1.348).
  - `CLAUDE_CODE_WEB_SEARCH_MODEL` (2.1.349).
  - `customHeadersHelper` (2.1.341).
  - `CLAUDE_CODE_DISABLE_ACCOUNT_DIALOG` (2.1.339).
  - `sandbox.allowNewRepositories` (2.1.346); no sandbox is configured here.
  - MCP events, MCP tasks, and skills from MCP servers (beta, 2.1.347 and 2.1.349).
- **Not relevant here:**
  - Bedrock, Vertex, and Foundry sign-in or models.
  - Managed-only keys: `lockedEffortLevel`, `permissions.webFetchAllowRulesSkipAsk`, `sandbox.allowManagedExcludedCommandsOnly`, `managed.require_loaded_settings`.
  - Self-hosted runner.
  - Linux sandbox binaries, TLS certificate checks, and Windows fixes.
  - OpenTelemetry.
  - `/design-*` removals.
  - `claude -p` account switching.

## 2026-12-25 Changelog Review

Claude Code 2.1.358. Checked against the changelog from 2.1.351 and the settings and model configuration references; no settings changed and no token effects were measured.

- **Opus 5.6 and Sonnet 5.6** (2.1.354) are what `opus` and `sonnet` now resolve to, with a 1M window and default effort `medium`. The settings files here set `model: "opus"`, so those sessions move to Opus 5.6.
- **Saved 5.5 levels do not carry over.** No `modelSettings` here names a 5.6 model.
  - As a project file, the top-level `effortLevel` applies to the 5.6 models: `medium` in `.claude/settings.json`.
  - Copied to `~/.claude/settings.json`, the top-level key is ignored for them, so they run at their `medium` default. Sonnet therefore drops from the `high` set for 5.5.
  - A project top-level `effortLevel` outranks a level saved in user settings, so in this repository a saved `/effort` pick for a 5.6 model does not decide later sessions.
  - For other levels, add `claude-opus-5-6` and `claude-sonnet-5-6` entries to `modelSettings`.
- **Full model IDs stay on 5.5:** `CLAUDE_CODE_SUBAGENT_MODEL` (dormant while `Agent` is denied) and `fallbackModel`.
- **`autoCompactWindow`:** a window saved per model for 5.5 does not carry over. The top-level key in `.claude/settings.json` (`"auto"`) and `.claude/settings.subagents.json` (`500000`) is not tied to a model.
- **Auto mode shows Claude the `permissions.deny` rules** (2.1.353), so scoped rules such as `Read(**/.env)` may now add a little context, unlike the "save nothing" note above. Unmeasured.
- **Auto mode and ask rules** (2.1.352): a recursive delete that the safety check flags is blocked even when an ask rule covers it. Affects `.claude/settings.ask.json`.
- **Skills from MCP servers are generally available** (2.1.353), superseding the beta note of 2026-12-17.
- **`/doctor prompt-audit`** (2.1.354) now flags writing-style rules such as "sacrifice grammar". That phrase was removed from `skills/agent-driven-development/communication/SKILL.md` and `AGENTS_STANDALONE.md` on 2026-12-28. The audit itself was not run.
- **Idle compaction** repeating while freeing little was fixed (2.1.353). `idleCompaction` stays `false`.
- **Notification changes** are in [`notifications.md`](notifications.md#changes-in-21352-to-21358).
- **Nothing else needs a config change.** 2.1.351 and 2.1.355 to 2.1.358 list only reliability fixes and one Windows auto mode change.

## Prefix Cost Model

Caching is keyed on an exact token prefix, not on a session, so separate chats sharing a prefix hit the same cache. Claude Code layers it: global static (system prompt and tools), then project (`CLAUDE.md` and repository guidance), then per session messages.

A prefix of size `N` costs `N * 1.25` as a cache write on a miss and `N * 0.1` as a read on every later request. Reads dominate by volume, so caching reduces prefix cost but never removes it. Cutting prefix tokens beats caching them.

Savings scale as `prefix / average context`. Many short chats keep average context low and make the prefix a larger share. Long sessions make it negligible.

## This Repository Invalidates Its Own Cache

`AGENTS.md`, `CLAUDE.md`, and `skills/` are the project cache layer, and editing them is this repository's purpose. Any byte change invalidates that layer and everything downstream for later chats in this directory. Batch guidance edits rather than trickling them through a session.

## Subscription Priorities

On Claude Pro the ranking differs from API billing, where per token cost makes prefix trimming the obvious lever.

1. Keep auto compact on, or `/clear` between tasks. With compaction off and a large window, every turn pays a cache read on the full context. A session at 200k costs about 20k per turn, which exceeds the entire prefix saving across many chats.
2. Model choice. Opus consumes budget several times faster than Sonnet per token.
3. Feature flags, worth 18k once and then free forever.

Unverified: that subscription limits weight cache reads at the same 0.1x as API pricing. If they are weighted at full rate, context bloat costs more than modelled and item 1 matters more.

## Superseded Findings

Two earlier passes produced wrong numbers. Both failures had the same shape: something adjacent to the real question was measured and reported as the answer.

**2026-08-27, version 2.1.235.** Used `/context` row parsing and `--settings` list omission. Its deny list value of ~4.3k and its `Agent` value of ~1.3k were method artifacts. Its warning that print mode understates was correct and should have been heeded.

**2026-09-08, first pass, same day.** Measured everything with `claude -p` on Haiku. Reported stock as 17.4k and the saving as 34%. Both wrong. Worse, it listed `disableArtifact`, `disableWorkflows`, `disableAgentView`, and `disableRemoteControl` as non levers worth zero. They are the largest levers in the config. Print mode never loaded the tools they suppress.

| Claim | Then | Now |
| --- | --- | --- |
| Stock prefix | 15.4k, later 17.4k | ~27.6k |
| Total saving | ~4.3k, later 34% | ~19.3k (70%) |
| Feature flags | zero | the dominant lever, ~18k |
| `permissions.deny` list | ~4.3k | 2,540 on Opus |
| Deny `Agent` | ~1.3k | ~1.1k (2026-11-18) |
| `autoMemoryEnabled` | not measured | 693 on Opus, marginal |
