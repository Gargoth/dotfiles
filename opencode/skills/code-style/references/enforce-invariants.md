# Enforce Invariants

Choose representations that exclude invalid combinations. Do not represent one domain state with independent flags or optional fields that can contradict each other.

If the representation can exclude an invalid state, redesign the representation. Otherwise, validate the invariant at the boundary and fail explicitly when it is violated.

Do not add fallback values to make an invalid combination executable. Validate external values before they enter the representation. After construction, internal code can rely on the invariant.
