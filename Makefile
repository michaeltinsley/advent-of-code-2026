.DEFAULT_GOAL := help

UV ?= uv
DAY ?=
export DAY

.PHONY: help day test format format-check check

define select_day
case "$$DAY" in \
	[0-9]|0[0-9]|1[0-9]|2[0-5]) ;; \
	*) echo "DAY must be a number from 0 to 25 (e.g. make day DAY=1)" >&2; exit 1 ;; \
esac; \
number=$${DAY#0}; \
directory=$$(printf 'days/day_%02d' "$${number:-0}"); \
if [ ! -d "$$directory" ]; then \
	echo "Day directory does not exist: $$directory" >&2; exit 1; \
fi
endef

help:
	@printf '%s\n' \
		'make day DAY=1     Run a daily solution (DAY=0 for the template)' \
		'make test DAY=1    Run tests for one day' \
		'make test          Run all tests' \
		'make format        Format all Mojo files under days/' \
		'make format-check  Check formatting without changing files' \
		'make check         Check formatting, then run all tests (CI)'

day:
	@$(select_day); \
	$(UV) run mojo run -I . --Werror "$$directory/main.mojo"

test:
	@set -eu; \
	if [ -n "$$DAY" ]; then \
		$(select_day); \
		set -- "$$directory"/test_*.mojo; \
	else \
		set -- days/day_[0-9][0-9]/test_*.mojo; \
	fi; \
	if [ ! -f "$$1" ]; then \
		echo 'No test files found' >&2; exit 1; \
	fi; \
	for file do \
		echo "Running $$file..."; \
		$(UV) run mojo run -I . --Werror "$$file"; \
	done

format:
	$(UV) run mojo format days

format-check:
	$(UV) run mblack --check --diff days

check:
	$(MAKE) format-check
	$(MAKE) test DAY=
