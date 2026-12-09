UV ?= uv
FISH ?= fish

.PHONY: sync test lint format format-check typecheck shellcheck fish-check check

sync:
	$(UV) sync --all-groups

test:
	$(UV) run pytest
	bash tests/ubuntu_setup_test.sh

lint:
	$(UV) run ruff check tests fish/tests opencode/dream.py

format:
	$(UV) run ruff format tests fish/tests opencode/dream.py

format-check:
	$(UV) run ruff format --check tests fish/tests opencode/dream.py

typecheck:
	$(UV) run ty check

shellcheck:
	$(UV) run shellcheck ubuntu_setup.sh tests/ubuntu_setup_test.sh

fish-check:
	find fish -name '*.fish' -print0 | xargs -0 -n1 $(FISH) --no-execute

check: lint format-check typecheck shellcheck fish-check test
