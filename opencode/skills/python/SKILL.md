---
name: python
description: Python code design, typing, validation, dataclasses, tests, and tooling guidance. Load before any task that touches `.py` files or Python projects, including fixing, refactoring, reviewing, or testing Python code.
---

# Python

## Design

- Use dataclasses for custom data types. Enforce their invariants in `__post_init__` so invalid instances are rejected at construction. Prefer frozen dataclasses for value objects.
- Parse raw input before construction and report construction errors at the input boundary. Functions receiving validated objects should not repeat invariant checks. Keep checks that depend on external state, such as file existence or permissions, at the point of use.
- Give every private `_` helper a tight one-line docstring (never multi-line); put capture-group notes (each group by number) and a comment naming a concrete boundary case and why it is valid or rejected (for example empty input, max length, or extra whitespace) beside the helper, even when tests cover it.

## Greenfield tooling

For new Python projects, default to mise for tool versions, uv for dependencies and environments, Ruff for linting and formatting, ty for type checking, pytest for tests, and Hypothesis for property-based testing. Use Hypothesis when a property should hold across many inputs; keep explicit examples for regressions and important boundaries.

Follow an existing project's toolchain unless the user asks to migrate it.
