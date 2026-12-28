---
name: spec-driven-development
description: Load when work spans several files or layers, changes behavior or shared contracts, needs material design decisions, or outgrows its first estimate, when the user asks for a plan, and before reading or writing `agents/knowledge/` or `agents/plans/`. Skip renames, copy edits, and isolated mechanical changes.
---

## Spec-Driven Development

A spec defines intended behavior; a plan records execution state. Default to lightweight acceptance criteria; use stronger artifacts for public contracts, migrations, security boundaries, or cross-repository work. Read only the relevant knowledge and plans.

### Source of Truth

Code, tests, schemas, and config define current behavior; requirements and specs define intended behavior; knowledge and plans only record reasoning and state.

- Confirm doc claims about current code in the code before acting; fix a wrong doc in the same change. When requirements change, change code first, then docs.
- Only the user changes acceptance criteria. A gap between them and code is remaining work, not a stale doc.
- Name owning files; do not copy signatures, config values, or flow. Small proposed contract examples are fine. Keep each fact in one place.

### Knowledge

`agents/knowledge/` holds topic files for what code cannot express and is costly to rediscover: architecture decisions with rejected alternatives and why, domain terms, invariants, ownership and affected-surface maps, conventions, and topic-specific do/don't rules.

Update the owning file when verified work establishes reusable knowledge or proves an entry stale; delete entries code no longer supports. Extend an existing file before adding one. Give a complex subsystem traced across many files, such as auth, caching, or deployment, one mapping file. Tutorials and API inventories go in references, progress in plans; general practices stay out unless a verified local choice or costly failure justifies them. Keep supplied API contracts under one owner.

### Plans

`agents/plans/` holds goal, numbered checkable acceptance criteria, decisions, open questions, risks, and ordered tasks. Search, then create or update a precisely named `.md` when the user asks for a plan or multi-step work must survive context loss; otherwise state the criteria before implementing. Date approved criteria changes.

- **Tasks:** one observable behavior across layers, with dependencies, files, and a checkpoint; riskiest first. If committing is authorized, commit at task boundaries.
- **Ready** means a fresh implementer needs no material design choices.
- **Status** stays near the top: remaining checkpoints, dependencies, and local versus released. Rewrite changed decisions to current truth with one dated line on what they replaced. Link evidence and its commit; do not inline it. Indexes only navigate.
- **Open questions**, including risks awaiting someone's answer, have an ID, owner, what they block, and a recommendation. Move answers into decisions or knowledge.
- **Risks** include unverified external assumptions, each with its settling check. Stage compatibility for migrations that cannot land in slices.
- **Long or unattended runs** first record the completion check, what may be touched, time, token, and round limits, and who approves; record why a run stops early.

Settle minor details by investigation. Present options for decisions affecting scope, behavior, compatibility, architecture, security, or migration; in a requested draft, record them as open decisions, which block implementation, not the plan.

Public-contract, migration, security-boundary, and cross-repository plans need rejected alternatives with trade-offs and an independent review (fresh session, subagent, or reviewer) before implementation. Give the reviewer the plan and the code it names, never the conversation or your conclusions. It restates the plan first, and any part it cannot restate blocks; then it challenges assumptions, scope, compatibility, risks, and verification. Resolve material findings or record them as open decisions. A failed or empty review did not run; if none is available, record that and ask whether to proceed.

### Implementation

- On resume, re-read the plan, re-verify its claims in code, trust code over recorded state, and continue from the first incomplete task.
- Record verified facts and unlisted files as they emerge. A task is done only when its checkpoint passes.
- At task boundaries or past ~200 lines, move durable decisions to knowledge and cut detail that linked evidence holds.
- Pause and resolve with the user when a material decision is uncovered, a request contradicts the goal or criteria, or a criterion is ambiguous or impossible. In authorized unattended work, take the reversible default, log why, and flag it in the final report; still pause for irreversible choices.
- To complete: verify each criterion against the code, move durable decisions to knowledge, and mark the plan complete at the top, keeping its acceptance and verification history. Delete it only if acceptance, rationale, evidence, and rejected paths survive elsewhere and repository rules permit.
- Mark superseded plans with their successor. Finished plans are history, never open tasks or current contracts.
