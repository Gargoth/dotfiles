# Narrow Error Boundaries

Catch only an expected failure from the smallest operation that can produce it. Preserve unexpected failures and their original causes. Exclude cancellation, interruption, and other platform-defined control-flow signals from ordinary error handling.

Make one explicit decision: recover, propagate, or terminate an owned operation. Recover only with an explicit fallback or other recovery action. Propagate unchanged or with native cause chaining when caller-relevant context is added. Terminate through the boundary's failure contract after cleanup and telemetry.

Do not add `try` blocks preemptively. Let pass-through layers propagate failures without noise.
