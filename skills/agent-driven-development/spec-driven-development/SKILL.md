---
name: spec-driven-development
description: Load when work spans several files or layers, changes behavior or shared contracts, needs material design decisions, or outgrows its first estimate, when the user asks for a plan, and before reading or writing `agents/knowledge/` or `agents/plans/`. Skip renames, copy edits, and isolated mechanical changes.
---

## Spec-Driven Development

A spec defines intended observable behavior and constraints; a plan records execution state. Default to lightweight acceptance criteria; add stronger artifacts for public contracts, migrations, security boundaries, or cross-repository work.

Read only the relevant knowledge and plan files.

### Source of Truth

Code is the source of truth for current behavior: source, tests, schemas, configuration, and other files the system runs from. Task requirements and specs define intended behavior. Knowledge and plans are helpers: they record reasoning and execution state rather than duplicate current implementation.

- Verify before trusting. Treat every knowledge or plan claim about current code as a lead; confirm it in code before acting on it.
- Code wins over docs about current behavior.
- When your change makes knowledge or another doc outdated, change code first, then update the doc in the same change without being asked. Example: the user asks for a new enum entry, and knowledge describes that enum.
- When a doc had already drifted before your change, follow the code and mention the drift to the user; do not fix it unless asked. Example: knowledge says the enum has 4 entries, but the code already has 5.
- Acceptance criteria change only with the user's approval; a gap between them and code is remaining work, not a stale doc.
- Name owning files instead of copying current signatures, fields, config values, or flow. Keep small proposed contract examples when needed to clarify intent.
- Keep each durable fact in one place, written for repeated reading; reference it elsewhere.

### Knowledge

`agents/knowledge/` records, in concise topic-scoped files, the reasoning code cannot express:

- Architecture decisions, rejected alternatives, and why
- Domain terms and glossary
- Invariants and constraints
- Ownership, affected-surface maps, and navigation
- Conventions, recurring patterns, and topic-specific do/don't rules

Record only what is costly to rediscover. Update the owning file when verified work establishes reusable knowledge or your change makes an entry stale; delete entries your change makes obsolete. Search and extend existing files before adding new ones.

Explain decisions, rationale, constraints, and source owners. Put tutorials/API inventories in references, progress in plans. Keep general practices only for verified local choices or costly failures. Preserve supplied API contracts under one owner; link rather than copy.

### Plans

`agents/plans/` holds execution state: goal, decisions, open questions, risks, and ordered tasks with checkpoints. A plan steers work; it never defines current behavior.

Create or update a precisely named `.md` file, after a repository search, when the user asks to create, write, save, or produce a plan, or when multi-step work needs state that survives context loss.

Before writing:

1. Resolve minor details through code investigation and judgment.
2. Present options for unresolved decisions affecting scope, behavior, compatibility, architecture, security, or migration.
3. When the user requested a draft, record unresolved material choices as open decisions. They block implementation, not plan creation.

What a plan records:

- **Acceptance criteria:** record them in the plan's goal as numbered, checkable items, or state them before implementation when no plan is warranted. An approved change edits the item with its date.
- **Status:** keep status, remaining checkpoints, and dependencies near the top; distinguish local implementation from release.
- **Changes:** rewrite changed status, goals, and decisions to current truth, noting what each replaced in one dated line.
- **Evidence:** link it, with the commit it ran against, rather than inline it. Indexes navigate; owning plans hold progress.
- **Open questions:** give each an ID, owner, what it blocks, and a recommendation; a risk awaiting someone's answer is one. Move answers into the owning plan's decisions or knowledge and delete the question.
- **Risks:** record unverified external-system assumptions, each with its settling check.
- **Long or unattended runs:** before starting, record the completion check, what may be touched, time, token, and round limits, and who approves the result; record why a run stops early.

Tasks:

- Split work into ordered, independently verifiable tasks with a checkpoint each, riskiest or least certain first so a wrong design fails early.
- Prefer tasks delivering one observable behavior across layers; name dependencies, acceptance checks, and files touched.
- When committing is authorized, commit at task boundaries so a failed step costs one task, not the plan.
- Stage compatibility when migrations cannot land safely in behavioral slices.
- A plan is ready when a fresh implementer needs no material design choices.

### Independent Review

For public-contract, migration, security-boundary, or cross-repository plans, record rejected alternatives with concrete trade-offs and get an independent review (fresh session, subagent, or reviewer) before implementation; fresh context catches wrong turns baked into the original reasoning.

- Give the reviewer the plan and the code it names, never the conversation or your conclusions.
- The reviewer first restates the plan, and any part it cannot restate blocks.
- The review challenges assumptions, scope, compatibility, risks, and verification coverage; resolve material findings or record them as open decisions.
- A failed or empty review counts as not run. If review is unavailable, record that in the plan and ask the user whether to proceed.

### Implementation

- Update the plan as verified facts emerge, including unlisted files a task needs; mark a task done only after its checkpoint passes.
- At task boundaries or past ~200 lines, move durable decisions to knowledge and cut detail linked evidence holds.
- When implementation reveals a material decision the plan does not cover, a request contradicts its goal or acceptance criteria, or an acceptance criterion proves ambiguous or impossible, pause, record it in the plan, and resolve it with the user before continuing. When unattended work is authorized, take the reversible default instead, log it with its reason in the plan's decisions, and flag it in the final report; still pause for irreversible choices.
- When code has diverged from the plan's execution state, trust the code and revise the plan.
- When resuming, re-read the plan, re-verify in code every unverified claim about current code, then continue from the first incomplete task.
- When work traces a complex subsystem, such as authentication, authorization, caching, data sync, or deployment, across many files, create or extend its one knowledge file mapping that code.
- Before declaring completion, verify each acceptance criterion against the resulting code and reconcile knowledge and plan status; `engineering` skill owns running and reporting checks.
- On completion, move durable decisions to `agents/knowledge/` and link the owner; mark complete at the top and retain acceptance and verification history. Delete only if acceptance, rationale, evidence, and rejected paths survive elsewhere and repository rules permit.
- Mark superseded plans at the top with their successor. Completed and superseded plans are history, never open tasks or current contracts.
