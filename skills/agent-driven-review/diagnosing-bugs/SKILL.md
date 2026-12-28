---
name: diagnosing-bugs
description: Load when something is broken, failing, throwing, flaky, slow, or behaving unexpectedly, or the user asks to debug, find a root cause, or fix a defect. Runs an evidence-first loop. Diagnosis alone does not authorize a fix.
---

## Diagnosing Bugs

A request to diagnose authorizes investigation and explanation, not a fix, unless the task clearly includes one. Redact secrets, personal data, and sensitive headers from commands, logs, fixtures, and reports. Quote only decisive output.

### Evidence Loop

1. Reproduce the exact symptom with the tightest reliable pass/fail signal: test, command, request, browser check, replay, or minimal harness. If you cannot, state what was tried and request the smallest missing artifact instead of guessing.
2. Minimize it, removing inputs, callers, configuration, and steps one at a time while the failure persists.
3. Inspect the affected path, recent changes, boundaries, and a nearby working example. For performance, measure a baseline first.
4. Rank a few falsifiable hypotheses with predictions; test one variable at a time with the least invasive probe.
5. Name the root cause the evidence supports, distinct from symptoms, correlated failures, and speculation.

### Fix and Verify

When authorized:

- Change the narrowest root-cause seam; no bundled refactors or adjacent cleanup.
- Turn the reproduction into a regression test at an observable seam when practical: failing before, passing after. Explain its absence otherwise.
- Re-run the original, unminimized reproduction and surrounding checks.
- Remove temporary logs, probes, fixtures, and harnesses unless they became intentional.
