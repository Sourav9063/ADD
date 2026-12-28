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

Use merge-base form for branches and pull requests, so changes the base gained later do not appear as reversals. Use direct two-ref form to compare two exact states. Say which form you used.

## Workflow

1. Inspect minimal context:
   - `git status --short`
   - `git branch --show-current`
   - `git diff --stat <target>`
   - `git diff --name-only <target>`

2. Read the diff first. Open only files/hunks needed to confirm risk. Use `git show <ref>:path`, nearby files, or docs only when old behavior, shared contracts, or ownership are unclear.

3. Prioritize risky areas:
   - Auth, permissions, sessions, cookies, env, config, redirects, secret handling.
   - API boundaries, validation, persistence, SQL, transactions, DB writes.
   - Cache invalidation, navigation/routing, error handling, logging, shared state.
   - Data shapes, null handling, URL params, pagination, filters.
   - File/network access, uploads/downloads, external calls, dependencies.
   - Tooling, docs, migrations, generated output that can break commands or mislead.

4. Before concluding, list what could be wrong and name the check or screenshot that would show each. If nothing turns up, look once more from another angle.

5. Verify narrowly:
   - Run lint/check command unless docs-only or user says skip.
   - Run build/typecheck command when runtime or typed surface changed.
   - Run focused tests for changed risky logic.

## Review Checklist

- Security: auth bypass, permission regression, IDOR, CSRF/XSS/SSRF, secret leakage, unsafe redirects, insecure cookies/sessions, injection risk, path traversal, unsafe file upload/download.
- Correctness: wrong data shape, unchecked null/undefined, stale cache, broken pagination/filter/search params, contract mismatch, hidden runtime assumptions, race conditions, non-idempotent retries.
- Architecture, judged against `engineering` and `coding`: separation of concerns, logic in appropriate layer, clear module ownership, contained side effects, respected public contracts, shallow modules that push internals onto callers, one concept implemented on both sides of a boundary with no shared seam.
- Maintainability: duplication that can drift, unexplained magic values, speculative abstraction, dead code, unclear naming, inconsistent local patterns, needless public API expansion.
- Data safety: missing transaction/rollback safety, unsafe migration/backfill, backward-incompatible schema or API change, data loss/corruption risk.
- Reliability: resource leaks, unbounded work, timeout/retry mistakes, missing cancellation/cleanup, noisy or sensitive logs.
- Type quality: unsafe types/casts, ignored async failures, swallowed exceptions, missing validation or narrowing for external input.
- Dependencies: vulnerable package, unexpected license/runtime requirement, supply-chain risk, generated lockfile/tooling drift.
- Tests/CI: missing focused coverage for risky logic, lint/build/type failures, docs/tooling that mislead users or break commands.

## Finding Rules

- Judge repository standards and the originating specification as separate axes. Code can satisfy local conventions and still miss the requested behavior; report each gap under its own axis.
- Lead with a one-line verdict (ready, needs fixes, or blocked) and whether the review was independent (fresh context) or a self-review; a self-review never satisfies a required independent review. Then list findings, ordered by severity.
- Each finding needs severity, file:line, concrete failure mode, a reproducing input, execution path, or focused check, and fix direction. Distinguish observed failures from reasoned risks and mark checks not run.
- Report style issues only when they create behavior or maintenance risk.
- Report gaps that affect correctness, security, requirements, or maintenance. Omit findings whose fix only guards a case that cannot occur.
- List bugs that predate the change separately; they do not affect the verdict unless the change makes them worse.
- If no issues, say no blocking findings and state verification coverage/residual risk.
- Mention uncertain assumptions separately, not as facts.

Severity:
- Blocking: build/lint/CI break, security issue, data loss, auth bypass, major runtime failure.
- High: likely user-facing regression, permission/cache/data correctness issue.
- Medium: edge-case bug or maintainability risk likely to cause defects.
- Low: small quality/test gap with limited blast radius.

## Output

```md
**Verdict:** ready | needs fixes | blocked - independent | self-review

**Findings**

- **Blocking:** path:line - concise problem.
  Impact: concrete failure mode.
  Evidence: reproducing input/path/check, labeled observed or reasoned.
  Fix: direct remediation.

**Verification**

- Lint/check: pass/fail/blocked/skipped with reason
- Build/typecheck: pass/fail/blocked/skipped with reason

**Notes**

- Diff used: exact refs and form
- Residual risks/assumptions
```

Keep answer concise. No praise. No generic checklist dump.
