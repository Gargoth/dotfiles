# Validate at Boundaries

Treat data from users, files, databases with untyped fields, networks, subprocesses, and external libraries without trustworthy type contracts as untrusted. Validate it at the first boundary controlled by the application.

Reject missing fields, extra fields, invalid variants, and incorrect primitive types according to the contract. Do not use permissive containers or casts as substitutes for validation.

After validation, internal code can rely on the invariant instead of repeatedly treating trusted values as untrusted. If a value can change, its owner must preserve the invariant. Do not revalidate values already guaranteed by a typed, trusted dependency unless crossing a new trust boundary.
