# Test-Double Admission

Use these diagnostics before accepting a test whose evidence depends on test doubles.

## Circular Fixture Test

Reject a test when test double A produces `X`, the subject orchestrates collaborators, and the assertion only proves that test double B received `X` or a mechanical representation of `X`. The configured fixture and interaction assertion form a closed loop with no independent evidence.

Move the subject under test to the minimal project-owned transformation and derive the expected result from the invariant rather than from either test double.

## Boundary Substitution Test

A test double cannot prove how the replaced boundary interprets commands, produces results, performs effects, enforces constraints, manages lifecycle, or changes state. Use the real boundary at the appropriate test level when any of those behaviors is the claimed invariant.

## Independent-Oracle Test

Change the configured collaborator output mentally. If the expectation is obtained by copying or mechanically reshaping that configured output, the test lacks an independent oracle. Derive the expected result separately from project policy or an independently specified contract.

## Observable-Outcome Test

Mentally remove every interaction assertion. If no meaningful project-owned postcondition remains, the test verifies wiring.

## Narrow Interaction Exception

Invocation, omission, count, or order may be asserted only when that interaction is itself a stable project-owned observable contract, not merely the current implementation path.

## Replacement Choices

- A pure test for independently specified project policy.
- A contract or integration test for real boundary compatibility, interpretation, effects, lifecycle, constraints, or resulting state.
- No test, with the coverage gap recorded when protection is still required but the harness is absent.
- Deletion when the existing test is misleading and protects no project-owned invariant.
