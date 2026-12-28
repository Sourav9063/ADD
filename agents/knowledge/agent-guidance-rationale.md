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

## Compaction (2026-12-28)

At the user's request, all seven `agent-driven-development/` and `agent-driven-review/` skill bodies were rewritten more densely; the wordier originals are in commit `1c04e18`. Rules that differ from a model's defaults keep full sentences. Well-known practice, such as concurrency, error handling, and vulnerability classes, is reduced to cue words because naming it is enough. `reviewing-changes` points its design risks at `engineering` and `coding` instead of restating them. With the user's permission, `coding`'s Structure, Smells, and Restraint sections were then compacted too, keeping every named smell. Skill descriptions were rewritten to open with when to load, because Claude Code sessions in the user's projects edited code without loading `coding` or `engineering`; `coding` now names shell edits, and `engineering` names CI, branching, and audits. Kept verbatim: `engineering`'s senior-review and "impress" lines and "Questions Are Read-Only". A follow-up review found the token saving worth only cents per session, so the lasting reasons are clearer triggers and one owner per rule: resource release and duplicated knowledge belong to `coding`; least privilege, cohesion, simplicity, override order, and out-of-scope findings belong to `engineering`; reading `MEMORY.md` belongs to `project-memory`. That pass also restored rules the rewrite had lost or distorted. `coding` deliberately repeats two short cues, cohesion and coupling, and fixing within scope, because it can load without `engineering`. The standalone bundle is now generated from the skills because hand mirroring doubled every edit. No trigger or behavioral comparison was run; if a rule starts being missed, restore its fuller wording first.

## Avoided Duplication

- Add no further generic planning, testing, or verification rules without repeated failures or a confirmed cross-tool gap.
- Do not copy project-specific operational context into the reusable ADD layer.
- Visual-direction owns the show-rather-than-describe principle; landing-page-design points to it at the feature/proof decision so the rule is discoverable without maintaining two copies.

## Audit Follow-Up

The 2026-09-06 audit (`docs/skills-audit-2026-09-06.md`) was applied as a focused correctness pass: authentication, accessibility, replay safety, contradictory UI rules, and request-authorization and commit-authority clarifications, with no new stack prescriptions and shorter combined skill bodies. The user superseded the request-authorization interpretation on 2026-10-20: preserve `communication`'s strict questions-read-only rule until approval. Broad taste edits, catalog restructuring, extra lifecycle machinery, and other proposals were deferred.
