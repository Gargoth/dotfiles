# Fail Impossible States

Treat an impossible-state claim as a commitment. Enforce the invariant at the boundary and terminate the operation when it fails.

Do not weaken a type, introduce an arbitrary default, skip the operation, or continue with partial state after an invariant violation. Handle invalid external input as an expected result at the trust boundary. Use an always-active failure mechanism after validation or when internal construction guarantees the invariant.
