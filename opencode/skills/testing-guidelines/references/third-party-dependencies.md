# Third-Party Dependencies

Do not test that a library parses, validates, serializes, queries, retries, renders, or raises errors according to its documented contract. A transparent wrapper does not transfer ownership of that behavior to the project.

Replacing a dependency with a test double does not transfer ownership either. Do not recreate a dependency-owned invocation protocol with interconnected doubles and call it compatibility testing. Only a contract or integration test against the independently implemented boundary can establish that compatibility.

When a schema uses project-owned domain logic, extract that logic into a pure predicate or transition and test it directly. Do not use schema parsing as the test harness for business policy.

The same rule applies to schema libraries, ORMs, context managers, UI primitives, and test doubles when they only provide their documented behavior.
