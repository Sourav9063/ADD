# Potential Improvements

Ideas to consider. Nothing here is decided or applied.

## Load `agents/MEMORY.md` every session

**Problem:** Claude Code does not load `agents/MEMORY.md` itself. Its rules reach a session only when the agent follows the `project-memory` skill and reads the file.

**Proposal:** import it in `CLAUDE.md` and keep `autoMemoryEnabled: false`.

```md
@AGENTS.md
@agents/MEMORY.md
```

- **Cost:** about 1.3k tokens per session (estimate: 5,165 characters / 4), growing with the file.
- **Ownership:** `project-memory` still owns updates and compression.
- **Scope:** Claude Code only. Other tools still rely on the skill.

**Alternative, not recommended:** point auto memory at `agents/` from `.claude/settings.local.json`.

```json
{
  "autoMemoryEnabled": true,
  "autoMemoryDirectory": "~/Documents/Personal/ADD/agents"
}
```

- The setting takes a directory, not a file, and the path must be absolute or start with `~/`.
- Claude would treat the curated `MEMORY.md` as its own index and add topic files beside `knowledge/` and `plans/`.
- It conflicts with `docs/AI.md`: "I do not use auto memory as source of truth."
- Auto memory costs about 693 tokens on Opus, a lower bound measured in `agents/knowledge/harness-context-tuning.md`.

Source: [Claude Code memory docs, storage location](https://code.claude.com/docs/en/memory#storage-location), checked 2026-12-25.
