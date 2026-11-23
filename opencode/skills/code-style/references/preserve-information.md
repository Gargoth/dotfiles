# Preserve Information

A lower layer must preserve information that a caller can use to make policy decisions. Normalize representation, but do not collapse distinct provider states into one convenient result.

Keep caller-owned choices outside the lower layer: continuation, selection, flattening, fallback, retry, persistence, caching, and domain filtering.

Translate vendor-specific shapes into package-owned values when that creates insulation. Preserve every distinction required for correct caller policy.
