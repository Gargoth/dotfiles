---
name: testing-guidelines
description: Language-agnostic test-admission rules for project-owned behavior and meaningful sans-I/O evidence. Use when adding, retaining, removing, or reviewing tests.
---

# Testing Guidelines

A meaningful test protects an exact project-owned invariant with an independently derived oracle at a level capable of observing a realistic defect. Reject tests that merely restate test-double configuration, third-party libraries, or transparent wiring.

## Test Admission

Test only behavior the project owns; assume third-party libraries (schema libraries, ORMs, context managers, UI primitives, test doubles) are already verified against their documented contracts. Add or retain a test only when all of the following hold:

- Name the exact project-owned invariant protected (without collaborator API details such as method names, command shapes, or response fields).
- Name a realistic defect that violates that invariant and causes the test to fail.
- Derive the expected result independently of test-double configuration.
- Select the lowest test level capable of observing that defect.
- Treat missing contract or integration infrastructure as a coverage gap; test doubles cannot substitute for it.

Project-owned behavior includes business rules and calculations, state-machine transitions and exhaustive decisions, domain-meaningful transformations, selection/retry/fallback/caching/persistence policy, and error translation adding a stable project contract.

- **Third-party & schema logic**: Neither a transparent wrapper nor a test double transfers ownership of dependency behavior. Do not recreate a dependency invocation protocol with interconnected doubles and call it compatibility testing. When a schema embeds project-owned domain logic, extract it into a pure predicate or transition and test it directly rather than using schema parsing as a harness.
- **Transparent wrappers**: Do not test wrappers that only forward inputs or return a dependency's result unchanged; mechanical renaming, wrapping, serialization, omission, filtering, or forwarding does not automatically create project-owned behavior.
- **Property vs. example tests**: Prefer property-based testing for invariants that hold across many inputs; keep explicit examples for key boundaries and regressions, and fixed cases when generated inputs add no evidence.

## Test-Level Selection

Choose the lowest level that can observe the named defect, and avoid duplicating behavioral cases across levels without identifying an additional guarantee:

- **Pure**: Project-owned decisions, calculations, parsing, state transitions, and transformations.
- **Contract**: Compatibility between independently implemented boundaries.
- **Integration**: Real boundary interpretation, effects, resource lifecycle, enforced constraints, or resulting state.
- **Interaction**: Only when invocation, omission, count, or order is itself a stable project-owned observable contract.
- **Coverage gap**: When no available level can observe the defect, record the gap and verification limit.

Keep resource acquisition and effects in entry points, drivers, and boundary adapters. When owned policy prevents an effect, test the policy directly; assert omission at the boundary only when non-invocation is itself the owned postcondition.

## Test-Double Diagnostics

Apply these diagnostics before accepting any test relying on test doubles:

- **Circular Fixture**: Reject when double A produces `X`, the subject orchestrates collaborators, and the assertion only proves double B received `X` or a mechanical reshape of `X`. Move the subject to the minimal project-owned transformation and derive expectations from the invariant.
- **Boundary Substitution**: A double cannot prove how the replaced boundary interprets commands, produces results, performs effects, enforces constraints, manages lifecycle, or changes state; use the real boundary at the appropriate level.
- **Independent-Oracle**: Mentally change the configured collaborator output; if the expectation is copied or mechanically reshaped from it, there is no independent oracle. Derive expectations from project policy or an independent contract.
- **Observable-Outcome**: Mentally remove every interaction assertion; if no meaningful project-owned postcondition remains, the test verifies wiring.
- **Narrow Interaction Exception**: Invocation, omission, count, or order may be asserted only when that interaction is itself a stable project-owned observable contract, not merely the current implementation path.

**Replacement Choices**:
1. A pure test for independently specified project policy.
2. A contract or integration test for real boundary compatibility, interpretation, effects, lifecycle, constraints, or state.
3. No test, recording the coverage gap when protection is still required but the harness is absent.
4. Deletion when the existing test is misleading and protects no project-owned invariant.

## Existing-Test Review

Delete any test that only repeats third-party docs, asserts schema-library mechanics, verifies a one-to-one forwarding wrapper (deleting the wrapper would leave the same test against the dependency), asserts test-double configuration or mechanically mirrors a double's output, checks getters/constructors/field assignment without behavior, or exercises framework plumbing without a project-owned contract. Never preserve a useless test for coverage; coverage shows execution, not verification.
