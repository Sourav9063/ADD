---
name: reviewing-changes
description: Review a branch, merge or pull request, commit range, or uncommitted working tree for security, correctness, architecture fit, maintainability, and verification risks. Use when explicitly asked for a review. Ask for the target when it is ambiguous.
disable-model-invocation: true
---

# Reviewing Changes

Resolve the review target before reading any diff. Ask when it is ambiguous.

| Target | Diff |
| --- | --- |
| Uncommitted work | `git diff` and `git diff --staged` |
| Commit range | `git diff <from> <to>` |
| Branch or PR against a base | `git diff <base>...HEAD` |

Merge-base form (`...`) keeps changes the base gained later from appearing as reversals; direct two-ref form compares two exact states. Say which you used.

## Workflow

1. Run `git status --short`, `git branch --show-current`, `git diff --stat <target>`, and `git diff --name-only <target>`.
2. Read the diff first. Open other files, or `git show <ref>:path`, only to confirm a risk or clarify old behavior, contracts, or ownership.
3. Work through the risks below, highest impact first.
4. Before concluding, list what could be wrong and the check or screenshot that would show each. If nothing turns up, look once more from another angle.
5. Verify narrowly: lint unless docs-only or the user says skip; build/typecheck when runtime or typed surface changed; focused tests for risky logic.

## Risks

- **Security:** auth or permission bypass, IDOR, CSRF/XSS/SSRF, injection, path traversal, secret leakage, unsafe redirects, cookies/sessions, or file handling.
- **Data:** missing transaction or rollback, unsafe migration/backfill, incompatible schema or API change, loss or corruption.
- **Correctness:** wrong shape, null handling, stale cache, broken routing/pagination/filter/URL params, contract mismatch, hidden runtime assumptions, races, non-idempotent retries.
- **Reliability:** leaks, unbounded work, timeout/retry mistakes, missing cancellation, ignored async failures, swallowed exceptions, noisy or sensitive logs.
- **Design:** judge against `engineering` and `coding`, especially logic in the wrong layer, unclear ownership, uncontained side effects, unsafe types, shallow modules, one concept on both sides of a boundary with no shared seam, duplication that can drift, speculative abstraction, dead code, needless public API.
- **Dependencies and tooling:** vulnerable packages, license/runtime/supply-chain risk, lockfile drift, docs, config, or generated output that misleads or breaks commands.
- **Tests:** missing focused coverage for risky logic.

## Finding Rules

- Judge repository standards and the originating specification separately: code can satisfy conventions and still miss the requested behavior.
- State whether the review was independent (fresh context) or a self-review; a self-review never satisfies a required independent review.
- Each finding needs severity, file:line, concrete failure mode, a reproducing input, execution path, or focused check, and fix direction. Distinguish observed failures from reasoned risks and mark checks not run.
- Report only gaps that affect correctness, security, requirements, or maintenance. Omit style without such risk and fixes that only guard a case that cannot occur.
- List bugs that predate the change separately; they do not affect the verdict unless the change makes them worse.
- With no findings, say so and state verification coverage. Keep uncertain assumptions separate from facts.

Severity:
- Blocking: build/lint/CI break, security issue, data loss, auth bypass, major runtime failure.
- High: likely user-facing regression, permission/cache/data correctness issue.
- Medium: edge-case bug or maintainability risk likely to cause defects.
- Low: small quality/test gap with limited blast radius.

## Output

```md
**Verdict:** ready | needs fixes | blocked - independent | self-review

**Findings** (by severity)

- **Blocking:** path:line - concise problem.
  Impact: concrete failure mode.
  Evidence: reproducing input/path/check, labeled observed or reasoned.
  Fix: direct remediation.

**Verification**

- Lint, build/typecheck, tests: pass/fail/blocked/skipped with reason

**Notes**

- Diff used: exact refs and form
- Residual risks/assumptions
```

Keep it concise. No praise. No checklist dump.
