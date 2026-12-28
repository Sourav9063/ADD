# Agent Guidance Rationale

[AGENTS.md](../../AGENTS.md) owns operational rules. This file records why the reusable guidance is shaped this way.

## Ownership

- Universal constraints live in the standalone core.
- Task-specific procedures live in skills, selected by their descriptions.
- Verified domain facts live in knowledge.
- Task execution state lives in plans.
- Curated learned rules applying across unrelated project tasks live in memory; feature and subsystem lessons belong to their topic knowledge owner even when learned from corrections.

## Composition

- ADD supplies a lightweight, vendor-neutral SDD and engineering layer, not a complete project guide.
- Each target repository adds its own stack, commands, architecture, conventions, generated-file workflow, safety boundaries, and scoped rules separately.
- Keep the reusable layer concise; add generic instructions only after observed agent friction or a confirmed cross-project need.

## Retained Guidance

- Keep explicit file and module-boundary guidance: agents otherwise tend to place unrelated React components in one file.
- Keep a rigorous-review and high-leverage quality expectation: the user values occasional results that exceed the obvious implementation.
- Express coding principles as direct actions, not named laws. The current rules already encode simplicity, YAGNI, realistic failure handling, understanding before removal, and tool-neutral judgment.
- The approved [WIP refinements](../plans/wip-guidance-refinements.md) put verification-process and parallel-write ownership in engineering: these hazards cross project and harness boundaries, while exact commands and isolation recipes remain project-specific.
- Review findings accept concrete source-supported execution paths when runtime access is unavailable. Distinguishing that evidence from observed failures keeps real risks reportable without inventing a reproduction.
- The [November refinements](../plans/knowledge-memory-plan-refinements.md) address observed topic-rule leakage, tutorial bulk, and ambiguous plan history. Preserve the distinction between intended contracts and current implementation, and keep historical acceptance and verification evidence when later work supersedes a plan.

## Compaction Reverted (2026-12-28)

All seven `agent-driven-development/` and `agent-driven-review/` skill bodies were rewritten more densely (commit `90b4dd8`). After reviewing the result, the user preferred the fuller, point-form text, so the bodies were restored from commit `27b1b84`. The token saving was worth only cents per session, and the rewrite had lost or distorted several rules. These improvements were kept:

- **Descriptions** open with when to load, because sessions in the user's projects edited code without loading `coding` or `engineering`. `coding` names shell edits; `engineering` names CI, branching, and audits.
- **One owner per rule:** resource release, duplicated knowledge, and deleting code a change makes dead belong to `coding`; least privilege, simplicity, override order, and out-of-scope findings belong to `engineering`; reading `MEMORY.md` belongs to `project-memory`.
- **Generated bundle:** `AGENTS_STANDALONE.md` is built from the skills because hand mirroring doubled every edit.

No trigger or behavioral comparison was run.

## Rules From Pathao Sessions (2026-12-28)

The user's Pathao transcripts and project memories showed corrections the core skills did not cover. Each became one short rule:

- **Git ownership** (`engineering`): at least five projects had recorded it separately. The staged-files sentence is there because "treat staged files as read-only" can stop an agent from editing them.
- **Final recheck** (`engineering`): the user had to ask for unrequested changes, unlikely guards, and comments to be removed after a fix. It says recheck, not reread, because the changes are already in context.
- **Sample before broad taste changes** (`engineering`): the seven-skill compaction was rejected only after all of it was done.
- **External data extremes** (`engineering`): the user twice had to ask about arbitrary status strings and large error counts.
- **Plain words and paste-ready output** (`communication`): repeated "what does this mean?" questions and requests for paste-ready formats.

Rejected: a script that checks plan and memory size, and a script that syncs skills into projects.

## Settled Rule Conflicts (2026-12-28)

- **Doc drift:** agents update docs their own change makes outdated, but only mention drift that was already there. This keeps `spec-driven-development` consistent with `engineering`. Trade-off: old entries stay wrong until the user approves a fix.
- **Preferences stated in a question:** agents answer, offer the memory entry, and wait, because questions are read-only. Direct corrections are still recorded right away.

## Avoided Duplication

- Add no further generic planning, testing, or verification rules without repeated failures or a confirmed cross-tool gap.
- Do not copy project-specific operational context into the reusable ADD layer.
- Visual-direction owns the show-rather-than-describe principle; landing-page-design points to it at the feature/proof decision so the rule is discoverable without maintaining two copies.

## Audit Follow-Up

The 2026-09-06 audit (`docs/skills-audit-2026-09-06.md`) was applied as a focused correctness pass: authentication, accessibility, replay safety, contradictory UI rules, and request-authorization and commit-authority clarifications, with no new stack prescriptions and shorter combined skill bodies. The user superseded the request-authorization interpretation on 2026-10-20: preserve `communication`'s strict questions-read-only rule until approval. Broad taste edits, catalog restructuring, extra lifecycle machinery, and other proposals were deferred.
