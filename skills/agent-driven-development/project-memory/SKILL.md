---
name: project-memory
description: Read `agents/MEMORY.md` before non-trivial work. Load this the moment the user corrects you, rejects a pattern, repeats an instruction, or states a preference, or a repository-wide decision is verified, and record the rule without being asked if it outlasts the task. Also load when `MEMORY.md` repeats itself or passes ~50 lines.
---

## Memory

`agents/MEMORY.md` holds repository-wide decisions and do/don't rules that defaults do not supply. Read it before non-trivial work. It binds, below `AGENTS.md` and narrower scoped instructions. If a new instruction conflicts with a rule, raise it and settle it before acting; never pick a side silently.

Rules spanning unrelated tasks go in MEMORY; feature and subsystem rules, even from corrections, go to `agents/knowledge/`; execution state goes to `agents/plans/`. Point, do not duplicate. Example: Git ownership in MEMORY; CRM update constraints in knowledge.

### Loop

1. Notice a correction, rejected pattern, repeated instruction, stated preference, or verified repository-wide decision that generalizes past this task.
2. Fix the work it names.
3. Write the rule before resuming the interrupted task, and apply it for the rest of the session.

A repeated correction is a memory failure: say so, find whether the rule was missing, unloaded, misunderstood, inapplicable, or contradicted, and fix that cause rather than adding emphasis or a duplicate.

For recurring mechanically preventable failures, propose ownership, type, validation, lint, test, hook, or permission-rule enforcement; implement only within authorized scope. Verify that it rejects an invalid case and accepts a valid one, then remove the redundant prose.

Existing patterns alone are not a preference: keep guesses out, and promote a lesson beyond its project only by explicit decision.

### Entries

One imperative line: the trigger and the required or forbidden behavior, for example "Do not add explanatory comments; let names and structure carry intent." Record the rule, not the incident; no task details, implementation specifics, or secrets. When the user overrides a rule, narrow or delete it and say which.

Past ~50 lines or on repetition, compress that session without relaxing any rule: merge entries into the strictest, narrowest wording, delete what another guide, skill, schema, linter, test, or later decision covers, and move domain facts to knowledge. Report each merge and deletion with a reason; when unsure, keep and ask.
