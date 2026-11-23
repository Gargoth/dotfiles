# Test-Level Selection

Choose the lowest test level that can observe the realistic defect named during test admission.

- Use a pure test for project-owned decisions, calculations, state transitions, and transformations.
- Use a contract test for compatibility between independently implemented boundaries.
- Use an integration test for real boundary interpretation, effects, resource lifecycle, enforced constraints, or resulting state.
- Use an interaction test only when invocation, omission, count, or order is itself a stable project-owned observable contract.
- When no available level can meaningfully observe the relevant defect, record the coverage gap and state the verification limit.

Keep resource acquisition and effects in entry points, drivers, and boundary adapters. When owned policy requires preventing an effect, test the policy directly. Assert omission at the boundary only when non-invocation is itself the owned postcondition.
