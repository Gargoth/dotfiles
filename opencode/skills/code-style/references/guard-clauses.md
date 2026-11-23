# Guard Clauses

Reject invalid, unavailable, or exceptional paths at the start of a procedure. Keep the successful path at the lowest nesting level.

Do not force unrelated failures through one generic fallback. Each guard must preserve the reason that stopped execution.
