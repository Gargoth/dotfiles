# No Fabricated Defaults

Do not replace missing required information with an invented value, arbitrary first item, empty collection, sentinel, or silent fallback. Preserve absence when it is valid. Fail explicitly when it violates the contract.

Use a default only when the domain contract defines that exact default. Place it at the boundary that owns the policy and name it so consumers can see the decision.

Do not use defaults to satisfy a type checker, simplify control flow, or conceal an incomplete migration.
