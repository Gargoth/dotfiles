---
name: testing-guidelines
description: Language-agnostic test-admission rules for project-owned behavior and meaningful pure or boundary tests. Load before adding, retaining, removing, or reviewing tests.
---

# Testing Guidelines

A meaningful test protects a specific rule your project owns, checks an expected result worked out from the rule itself (not from mock setup), and runs at a level that can catch a realistic bug. Reject tests that only repeat mock setup, test third-party libraries, or check pass-through glue code.

## Test Admission

Test only behavior your project owns; assume third-party libraries (schema libraries, ORMs, context managers, UI primitives, test doubles) already work as documented. Add or keep a test only when all of these hold:

- Name the exact project-owned rule it protects (without collaborator API details like method names, command shapes, or response fields).
- Name a realistic bug that breaks that rule and makes the test fail.
- Work out the expected result from the business rule itself, not by copying what a mock or fake returns.
- Pick the lowest test level that can catch that bug.
- Treat missing contract or integration test setup as a coverage gap; mocks and fakes cannot stand in for it.

Project-owned behavior includes business rules and calculations, state-machine transitions and exhaustive decisions, domain-meaningful transformations, selection/retry/fallback/caching/persistence policy, and error translation that adds a stable project contract.

- **Third-party & schema logic**: Wrapping a dependency or mocking it does not make its behavior yours. Do not recreate a dependency's call protocol with wired-together mocks and call it compatibility testing. When a schema holds project-owned domain logic, extract it into a pure helper and test it directly instead of testing through schema parsing.
- **Pass-through wrappers**: Do not test wrappers that only forward inputs or return a dependency's result unchanged; mechanical renaming, wrapping, serialization, omission, filtering, or forwarding does not by itself create project-owned behavior.
- **Property vs. example tests**: Prefer property-based tests for rules that hold across many inputs; keep explicit examples for key boundaries and regressions, and fixed cases when generated inputs add no evidence.
- **Naming, helpers, and organization**: Use plain, behavior-based test names instead of issue numbers or jargon. Add brief purpose docstrings to test helpers when their names and signatures do not make the setup or assertion obvious. Add `# Arrange` / `# Act` / `# Assert` comments to tests with non-trivial setup; omit them when the phases are already obvious. Keep tests for a distinct model in its own test module instead of appending them to another model's tests.

## Test-Level Selection

Choose the lowest level that can catch the named bug, and avoid repeating the same behavioral cases across levels unless a higher level proves something extra:

- **Pure**: Project-owned decisions, calculations, parsing, state transitions, and transformations (no I/O).
- **Contract**: Compatibility between two independently built boundaries.
- **Integration**: Real boundary parsing, side effects, resource cleanup, enforced constraints, or resulting state.
- **Interaction**: Only when calling, skipping, call count, or call order is itself a stable project-owned contract.
- **Coverage gap**: When no available level can catch the bug, record the gap and what remains unverified.

Keep resource acquisition and side effects in entry points, drivers, and boundary adapters. When project policy prevents a side effect, test the policy directly; assert that a call was skipped at the boundary only when not calling it is itself the required outcome.

## Test-Double Diagnostics

Apply these checks before accepting any test that uses mocks, stubs, or fakes:

- **Circular Fixture**: Reject when double A returns `X`, the code passes it through collaborators, and the assertion only proves double B got `X` or a mechanical reshape of `X`. Test the smallest project-owned transformation instead and derive the expected output from the rule.
- **Boundary Substitution**: A double cannot prove how the real boundary parses commands, builds results, causes side effects, enforces constraints, manages resource cleanup, or changes state; test against the real boundary at the right level.
- **Independent-Oracle**: Mentally change what the mock returns; if the expected output is copied or mechanically reshaped from it, the test has no independent check. Work out expected results from project policy or an independent contract.
- **Observable-Outcome**: Mentally delete every mock-call assertion; if nothing meaningful about what the code returns or leaves behind remains, the test only checks glue code.
- **Narrow Interaction Exception**: You may assert that a collaborator was called, skipped, called N times, or called in order only when that interaction is itself a stable project-owned contract, not just the current implementation path. If no repository doc or public contract states the count or order, delete the assertion and record the coverage gap instead.

**Replacement Choices**:
1. A pure test for independently specified project policy.
2. A contract or integration test for real boundary compatibility, parsing, side effects, lifecycle, constraints, or state.
3. No test, recording the coverage gap when protection is still needed but the harness is absent.
4. Deletion when the existing test is misleading and protects no project-owned rule.

## Existing-Test Review

Delete any test that only repeats third-party docs, checks schema-library mechanics, tests a one-to-one forwarding wrapper (deleting the wrapper would leave the same test against the dependency), asserts mock setup or mechanically mirrors a mock's output, checks getters/constructors/field assignment with no behavior, or exercises framework plumbing without a project-owned contract. Never keep a useless test just for coverage; coverage shows code ran, not that it works.
