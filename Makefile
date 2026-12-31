UV ?= uv
FISH ?= fish
NODE ?= node
PY_PATHS := fish/tests

.PHONY: sync test opencode-test lint format format-check typecheck shellcheck fish-check check

sync:
	$(UV) sync --all-groups

test:
	$(UV) run pytest
	bash tests/ubuntu_setup_test.sh

opencode-test:
	$(NODE) --test opencode/plugins/running-subagents/active.test.mjs opencode/plugins/spend/*.test.mjs

lint:
	$(UV) run ruff check $(PY_PATHS)

format:
	$(UV) run ruff format $(PY_PATHS)

format-check:
	$(UV) run ruff format --check $(PY_PATHS)

typecheck:
	$(UV) run ty check

shellcheck:
	$(UV) run shellcheck ubuntu_setup.sh tests/ubuntu_setup_test.sh herdr/scripts/*.sh niri/swap-workspaces.sh

fish-check:
	find fish -name '*.fish' -print0 | xargs -0 -n1 $(FISH) --no-execute

check: lint format-check typecheck shellcheck fish-check test opencode-test
