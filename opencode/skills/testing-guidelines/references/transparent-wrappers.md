# Transparent Wrappers

Do not test an HTTP client forwarding request parameters or another wrapper returning a dependency's result unchanged. Test a wrapper only when it adds project-owned behavior beyond delegation.

Mechanical renaming, wrapping, serialization, omission, filtering, or forwarding does not automatically create project-owned behavior. State the invariant without collaborator API details. If the invariant requires method names, command shapes, or response fields owned by the collaborator, the test is describing wiring rather than independent project policy.

If deleting the wrapper would leave the same test against the dependency, delete the test. Also delete the test when changing a configured collaborator result requires changing the expected result mechanically; that expectation is not an independent oracle.
