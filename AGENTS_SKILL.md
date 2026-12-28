## Load Skills First

Project memory, binding for every task: @agents/MEMORY.md

Skills hold this project's working rules. Seeing a skill's name or description is not loading it. Before the first action a row covers, load every skill in that row, even when the task looks small:

| Before you | Load |
| --- | --- |
| Send the first reply of a session | `communication`, `project-memory` |
| Write or edit code, tests, or scripts, by any tool including shell commands | `coding`, `engineering` |
| Change CI, deployment, configuration, schemas, or dependencies | `engineering` |
| Run an audit or inventory, or create, compare, or merge branches | `engineering` |
| Plan, work across several files, or touch `agents/plans/` or `agents/knowledge/` | `spec-driven-development` |
| Investigate an error, failure, or slowdown | `diagnosing-bugs` |

- Load a skill with the skill tool. If there is none, read its `SKILL.md` in `.claude/skills/` or `.agents/skills/`.
- If `agents/MEMORY.md` is not already in context, read it before acting.
- When the work changes type mid-session, such as a question turning into an edit, load the new row's skills before continuing.
- Load each skill once per session; load it again only if compaction dropped it.
- If a listed skill is not installed, say so once and continue.
