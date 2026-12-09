---
name: code-style
description: Language-agnostic code-design rules for explicit state, failure, ownership, and I/O boundaries. Use when implementing, refactoring, or reviewing code.
---

# Code Style

Keep code explicit, linear, and honest about state, failure, ownership, and side effects. Treat each directive as a language-agnostic semantic requirement mapped to the target language's native syntax, types, resource management, and compiler checks.

## Effective Strategies for Clear, Correct Code

1. Express control flow so the permitted state and successful path are easy to read.
   - **Affirmative conditions**: Name booleans after the valid or permitted state and test that state directly to avoid double negatives or mental truth tables. Do not invent inverse names just to remove one clear negation like `!isAuthenticated`.
   - **Guard clauses**: Reject invalid, unavailable, or exceptional paths at the start of a procedure so the successful path stays at the lowest nesting level. Preserve each guard's specific reason instead of collapsing unrelated failures into one generic fallback.
   - **Explicit over implicit**: Make decisions visible at the call site instead of relying on truthiness, coercion, hidden mutation, ambient state, order dependence, or silent fallbacks. Use implicit behavior only when the construct has one obvious meaning and cannot conceal a valid value or failure; never treat brevity as clarity.
   - **Conditional expressions**: Reserve concise conditional expressions (e.g., ternaries) for selecting one of two simple values. Never nest them or use short-circuit syntax (`a && b()`) for side effects, control flow, mutation, or multi-step branches.
2. Make valid state explicit and enforce it throughout the system.
   - **Enforce invariants**: Choose representations that make contradictory flags or optional-field combinations unrepresentable; otherwise validate at the boundary and fail explicitly. Never add fallbacks to make an invalid combination executable; once constructed, internal code relies on the invariant.
   - **Fail impossible states**: Handle invalid external input as an expected result at the trust boundary, then treat internal invariants as commitments. On violation, fail via an always-active mechanism instead of weakening types, inventing defaults, skipping work, or continuing with partial state.
   - **Exhaustive decisions**: Handle every member of a finite state space using the language's compiler-supported exhaustiveness mechanism when available so new or unknown members fail visibly instead of inheriting an unrelated fallback.
3. Keep failure, ownership, and information at their decision-owning boundaries.
   - **Narrow error boundaries**: Catch only expected failures from the smallest operation that can produce them, excluding cancellation, interruption, and platform control-flow signals. Make one explicit choice—recover with an explicit action, propagate unchanged or with native cause chaining, or terminate via the boundary's failure contract after cleanup and telemetry—and omit preemptive `try` blocks in pass-through layers.
   - **Resources own lifetimes**: Acquire a resource and bind its cleanup atomically using the language's deterministic-lifetime mechanism so it never exists uninitialized or observable after release. Guarantee cleanup on success, failure, and partial startup, releasing dependent resources before their dependencies.
   - **Preserve information**: Normalize vendor shapes into package-owned values without collapsing distinct provider states. Keep caller-owned policy (continuation, selection, flattening, fallback, retry, persistence, caching, domain filtering) out of lower layers.
   - **Lazy pagination**: Produce and validate pages incrementally, yielding complete pages when pagination metadata affects caller policy. Expose caller-controlled safety limits or continuation signals, detect invalid provider continuation (such as repeated tokens), and leave stopping and retry policy to the consumer.
4. Keep public contracts intentional.
   - **Field declarations**: Document fields directly on their declarations (not in the owning class's docstring or ORM/migration `comment=` metadata). Explain meaning or non-obvious behavior rather than repeating types, defaults, or validation rules.
   - **Validate at boundaries**: Treat data from users, files, untyped DB fields, networks, subprocesses, and untyped libraries as untrusted; reject missing/extra fields, invalid variants, and wrong primitive types at the first controlled boundary instead of using permissive containers or casts. Rely on invariants internally without revalidating already-trusted typed values unless crossing a new trust boundary; owners of mutable values must preserve their invariants.
   - **No fabricated defaults**: Preserve valid absence and fail explicitly on missing required data instead of inventing values, arbitrary first items, empty collections, sentinels, or silent fallbacks (never to satisfy a type checker, simplify control flow, or hide an incomplete migration). Place domain-defined defaults explicitly at the policy-owning boundary.
   - **Narrow public surfaces**: Expose only stable consumer capabilities, keeping construction details, raw vendor clients/responses, env loading, mutable lifecycle state, and internal helpers private. Leave package roots empty when no cohesive root API exists, and never re-export solely to shorten import paths or trigger unrelated initialization.
   - **Pure core, imperative shell**: Keep decisions, calculations, parsing, and state transitions sans-I/O in pure helpers testable on their own (for reconciliation, compute a plan separately from applying it). Keep I/O, logging, resource acquisition, and effect application in entry points and drivers without forcing transport or lifecycle logic into fake pure abstractions.
