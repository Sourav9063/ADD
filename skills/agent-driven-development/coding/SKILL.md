---
name: coding
description: Load before writing, editing, refactoring, or reviewing any code, test, or script, however small the change and whichever tool makes it, including shell commands. Covers naming, comments, control flow, state, errors, concurrency, smells, tests, and code-level security. Skip planning, diagnosis, prose, and pure config or data changes.
---

## Coding

`engineering` decides what to build; this decides what the lines look like. Match local style first. Make it work, make it right, make it fast, in that order, and optimize for the reader. When rules collide, such as DRY against YAGNI, use the priority order in `engineering`.

### Functions and Flow

- Use guard clauses: return early, drop `else` after a returning `if`, state conditions positively.
- Keep one abstraction level per function: orchestration expresses intent; boundary code owns encoding, serialization, and provider details.
- Split flags that select distinct operations, not boolean domain data. Never hide inputs in mutable fields to shorten signatures.
- Separate command from query, name side effects, default to pure functions, push I/O to the edges.
- Enforce call order through data dependencies or one owning operation.
- Name every meaningful constant.

### Naming

- Scale names with scope: `i` in a tight loop, `retryBackoffMs` in a module. Booleans read as predicates; avoid abbreviations a new reader must decode.
- Name caller intent: `scheduleRetry`, not `startRetryTimer`. Expose provider or algorithm details only when callers depend on them.
- Default to no comment. Comments state why: rationale, constraints, non-obvious behavior. Never narrate code, restate a condition or label, describe your edit, or excuse confusing code.
- At public boundaries, document what the signature cannot show: preconditions, ownership, units, thread-safety.
- A name that resists writing signals a design problem; fix the design.

### Data and State

- Prefer immutable values, the narrowest scope, and one source of truth; derive the rest. No global mutable state.
- Make illegal states unrepresentable. Parse, do not validate: convert untrusted input into a safe type once at the boundary, then trust it.
- Translate external payloads into your own vocabulary at one adapter.
- Do not lie to the type system: no `any`, unchecked cast, non-null assertion, or suppression comment standing in for real uncertainty.
- Distinguish absent, empty, and zero. Exact decimals for money, explicit instants and zones for time, locale-aware comparison for user text, range checks for overflow.

### Errors and Concurrency

- Handle or propagate every error with its cause; add a stable machine-readable code when callers branch on it. Surface it at the boundary that owns it; degrade only where the contract allows. No empty `catch`.
- Release resources on success, error, and cancellation with `finally`, `defer`, RAII, or the local equivalent.
- Share no mutable state without a lock; prefer passing ownership or a copy. Acquire locks in one order and never hold one across I/O, an `await`, or a callback without a documented invariant.
- Handle every async call and propagate cancellation. Keep blocking work off the event loop or request thread; wait on real signals, not sleeps.

### Structure

- Search for an existing helper, type, or error before adding one; extend its owner, never build a parallel implementation beside it.
- Follow the existing layout: constants, pure helpers, and cross-cutting utilities go in the module that owns their kind, not inline in the first consumer. Keep single-use definitions local.
- Prefer composition over inheritance. Add an abstraction, DRY, SOLID, or a pattern only where it clarifies a real boundary or removes duplicated knowledge.
- Keep cohesion high and coupling low, separate policy from mechanism, and expose behavior rather than internals: return a copy or read-only view, not a live collection.
- Make the change easy, then make the easy change.

### Smells

These are heuristics; repository standards prevail, and lint owns style. Fix within scope; mention the rest.

- **Modelling:** Mysterious Name, Primitive Obsession (give the concept a type), Data Clumps (bundle fields that travel together), Speculative Generality.
- **Placement:** Duplicated Knowledge (one owner for rules that change together, even twice; similar syntax alone is not enough), Feature Envy, Repeated Switches (centralize dispatch).
- **Module shape:** Shotgun Surgery (gather one change scattered across files), Divergent Change (split a module edited for unrelated reasons).
- **Indirection:** Message Chains (transparent data traversal is fine), Middle Man (keep intent boundaries), Refused Bequest (use composition).
- Extract shared policy into its existing owner, with actual caller choices as typed inputs. Success means fewer callers change when policy changes, not fewer repeated lines. Reject extractions that only relocate complexity or add shared state, and verify callers and contracts together.
- When shared code accumulates caller-specific branches, inline it and separate responsibilities before adding options.

### Restraint

- YAGNI: no speculative feature, abstraction, configuration, or docs that paraphrase code. Prefer boring technology.
- Add a guard, fallback, or validation only for a failure you can trace to a real source here. Do not defend required configuration or trusted internal values. Offer unlikely cases instead of building them.
- Delete only what your change makes dead, plus its debug output, commented-out code, and scaffolding.
- Optimize only measured bottlenecks, but treat unbounded and N+1 work as a defect: paginate queries, cap fan-out and retries, and keep queries out of per-row loops.

### Testing

- Test one observable behavior at the seam: a plausible regression fails the test, a behavior-preserving change does not. For critical behavior, break it temporarily to prove the test fails, then restore it.
- Finish one red-green-refactor cycle before the next. Reproduce a bug with a failing test first, confirming it exposes the intended defect; say so when that is impractical.
- Derive expectations from requirements or worked examples, never the implementation.
- Keep tests fast, isolated, and deterministic: no sleeps and no uncontrolled shared state, network, or external service.
- Cover realistic negative and edge cases of changed behavior; strengthen coverage for risky refactors. Before refactoring poorly understood code, capture current behavior in characterization tests; observed is not necessarily correct.
- Settle uncertain dependency behavior with focused experiments; keep contract tests where integration risk warrants. Do not mock what you do not own; wrap it and substitute the wrapper.

### Security

- Treat every caller outside your boundary as untrusted, including internal services; validate server-side.
- Parameterize queries and commands; encode output for its context. Fail closed.
- Never roll your own crypto. Read secrets from the environment or a secret manager; never commit them.
