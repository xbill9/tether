# Tethering test log: markdown records in tests/, helper scripts in bin/.
# Every target here is offline. Measuring burns cellular data and is not a make target.

PY_SCRIPTS := bin/tether-report bin/tether-interleave
SH_SCRIPTS := bin/tether-bus-check

.PHONY: all help test lint ruff check clean

all: help

help:
	@echo "make test    offline checks: scripts start, record ids match filenames, INDEX.md covers every record"
	@echo "make lint    ruff check + ruff format --check on the Python scripts in bin/"
	@echo "make ruff    same as make lint"
	@echo "make check   lint, then test"
	@echo "make clean   remove __pycache__ and .ruff_cache"

# The scripts have no .py extension, so ruff is given them by name.
# A NEW SCRIPT IN bin/ IS UNLINTED UNTIL IT IS ADDED TO PY_SCRIPTS.
lint:
	ruff check $(PY_SCRIPTS)
	ruff format --check $(PY_SCRIPTS)
	@echo "lint OK"

ruff: lint

# INDEX.md is maintained by hand and drifts silently (see CLAUDE.md), so test
# fails on any record without a row and any row linking to a missing file.
test:
	@for s in $(PY_SCRIPTS); do python3 $$s --help >/dev/null || { echo "FAIL: $$s --help"; exit 1; }; done
	@for s in $(SH_SCRIPTS); do bash -n $$s || { echo "FAIL: $$s syntax"; exit 1; }; done
	@echo "scripts OK"
	@fail=0; \
	for f in tests/*.md; do \
		stem=$$(basename $$f .md); \
		id=$$(sed -n 's/^id: *//p' $$f | head -1 | tr -d "\"'"); \
		[ "$$id" = "$$stem" ] || { echo "FAIL: $$f has id '$$id'"; fail=1; }; \
		grep -q "(tests/$$stem.md)" INDEX.md || { echo "FAIL: $$f has no INDEX.md row"; fail=1; }; \
	done; \
	for p in $$(grep -oE '\(tests/[^)]+\.md\)' INDEX.md | tr -d '()' | sort -u); do \
		[ -f $$p ] || { echo "FAIL: INDEX.md links missing $$p"; fail=1; }; \
	done; \
	[ $$fail = 0 ] || exit 1; \
	echo "records OK ($$(ls tests/*.md | wc -l) records)"

check: lint test

clean:
	rm -rf bin/__pycache__ .ruff_cache
