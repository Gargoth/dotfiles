---
name: code-style
description: Language-agnostic code-design rules for explicit state, failure, ownership, and I/O boundaries. Load before implementing, refactoring, or reviewing code, SQL schemas, or data models.
---

# Code Style

Keep code explicit, linear, and honest about state, failure, ownership, and side effects. Apply each rule using your language's native syntax, types, resource cleanup, and compiler checks.

## Effective Strategies for Clear, Correct Code

1. Write control flow so the valid case and happy path are easy to read.
   - **Affirmative conditions**: Name booleans after the valid or allowed state and test that state directly to avoid double negatives or mental truth tables. Do not invent inverse names just to remove one clear negation like `!isAuthenticated`.
   - **Guard clauses**: Reject invalid, missing, or error cases at the start of a function so the happy path stays flat. Keep each guard's specific reason instead of collapsing unrelated failures into one generic fallback.
   - **Explicit over implicit**: Make decisions visible at the call site instead of relying on truthiness, type coercion, hidden mutation, global state, order dependence, or silent fallbacks. Use implicit behavior only when it has one obvious meaning and cannot hide a valid value or failure; never mistake shorter code for clearer code.
   - **Conditional expressions**: Use short conditional expressions (like ternaries) only to pick between two simple values. Never nest them or use short-circuit syntax (`a && b()`) for side effects, control flow, mutation, or multi-step branches.
   - **Named shell-script flags**: Prefer named flags (like `--base VALUE --head VALUE`) over positional arguments for readability and fewer invocation mistakes.
2. Make valid state explicit and enforce it throughout the system.
   - **Enforce invariants**: Model data so contradictory flags or invalid optional-field combinations cannot be represented; otherwise validate at the boundary and fail explicitly. Never add fallbacks to make an invalid combination run; once built, internal code relies on the rule holding.
   - **Structured relational data**: Prefer typed relational tables with database-enforced constraints for queried or joined data. For write-once, read-whole snapshot data (such as provider responses or webhook payloads), always create a dedicated table keyed to the owner and store the snapshot as one JSONB payload column; remove that payload column from any shared mutable table, even when it has a type discriminator. Do not split snapshots across child tables or use nullable variant columns, multi-role `CHECK` constraints, or a payload column on a shared mutable table.
   - **Fail impossible states**: Handle bad external input as an expected error at the trust boundary, then treat internal rules as guarantees. When an internal guarantee breaks, fail via an always-on check instead of weakening types, inventing defaults, skipping work, or continuing with partial state.
   - **Exhaustive decisions**: Handle every case of an enum or union using your language's compiler checks when available, so new or unknown cases fail visibly instead of falling into an unrelated default.
3. Keep failure, ownership, and information at the boundary that owns the decision.
   - **Narrow error boundaries**: Catch only expected failures from the smallest operation that can produce them, excluding cancellation, interruption, and platform control-flow signals. Make one clear choice—recover with an explicit action, propagate unchanged or with native cause chaining, or fail via the boundary's error contract after cleanup and logging/metrics—and omit preemptive `try` blocks in pass-through layers.
   - **Resources own lifetimes**: Acquire a resource and bind its cleanup together using your language's automatic cleanup (like `with`, `defer`, or RAII) so it never exists uninitialized or gets used after release. Guarantee cleanup on success, failure, and partial startup, releasing dependent resources before their dependencies.
   - **Preserve information**: Map vendor shapes into project-owned types without collapsing distinct provider states. Keep caller-owned policy (continuation, selection, flattening, fallback, retry, persistence, caching, domain filtering) out of lower layers.
   - **Lazy pagination**: Fetch and validate pages one at a time, yielding whole pages when pagination metadata drives caller policy. Expose caller-controlled safety limits or continuation signals, catch invalid provider continuation (like repeated tokens), and leave stopping and retry policy to the caller.
4. Keep public contracts intentional.
   - **Field and record docs**: Document fields directly on their declarations (not in the owning class's docstring or ORM/migration `comment=` metadata). Explain meaning or non-obvious behavior instead of repeating types, defaults, or validation rules. Include concrete stored-value examples in domain-record docs so readers see what the record represents.
   - **Validate at boundaries**: Treat data from users, files, untyped DB fields, networks, subprocesses, and untyped libraries as untrusted; reject missing/extra fields, invalid variants, and wrong primitive types at the first boundary you control instead of using permissive containers or casts. Trust already-validated typed values internally without revalidating unless crossing a new trust boundary; owners of mutable values must keep their rules intact.
   - **No fabricated defaults**: Keep valid absence explicit and fail on missing required data instead of inventing values, arbitrary first items, empty collections, sentinels, or silent fallbacks (never to satisfy a type checker, simplify control flow, or hide an incomplete migration). Put domain-defined defaults explicitly at the policy-owning boundary.
   - **Narrow public surfaces**: Export only stable consumer capabilities, keeping construction details, raw vendor clients/responses, env loading, mutable lifecycle state, and internal helpers private. Leave package roots empty when no cohesive root API exists, and never re-export just to shorten import paths or trigger unrelated startup work.
   - **Pure logic, I/O at the edges**: Keep decisions, calculations, parsing, and state transitions pure and free of I/O so they can be tested on their own (for reconciliation, compute a plan separately from applying it). Put I/O, logging, resource acquisition, and side effects in entry points and drivers without forcing transport or lifecycle logic into fake pure abstractions.
