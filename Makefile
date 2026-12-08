.DEFAULT_GOAL := help

# nvim reads its config from $XDG_CONFIG_HOME/nvim, never from the current
# directory: without this, a worktree or the workspace checkout would test
# ~/.config/nvim. A per-checkout dir holds an nvim -> $(CURDIR) link; plugins
# and mason packages stay in the shared ~/.local/share/nvim.
TEST_XDG    := $(shell d="$${TMPDIR:-/tmp}/nvim-config-$$(printf %s '$(CURDIR)' | md5sum | cut -c1-8)"; \
                 mkdir -p "$$d" && ln -sfn '$(CURDIR)' "$$d/nvim" && echo "$$d")
NVIM        := XDG_CONFIG_HOME=$(TEST_XDG) nvim --headless
# Exclude test/fixtures: those are intentionally malformed for format-test
# / lint-test verification and would fail stylua --check.
LUA_FILES   := $(shell find lua test -name "*.lua" -not -path "*/fixtures/*" 2>/dev/null)
STARTUP_LOG := /tmp/nvim-startup.log
# Threshold from AGENTS.md "Done checklist". Override with
# STARTUP_BUDGET=N make startup-time.
STARTUP_BUDGET ?= 80
# stylua: prefer system install; fall back to mason's copy so users do
# not need a separate system install just to run `make lint`.
MASON_BIN := $(HOME)/.local/share/nvim/mason/bin
STYLUA    := $(shell command -v stylua 2>/dev/null || echo $(MASON_BIN)/stylua)

help: ## Show available targets
	@grep -hE '^[a-zA-Z][a-zA-Z0-9_-]*:.*?## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN{FS=":.*?## "} {printf "  %-18s %s\n", $$1, $$2}'

# Everything except check-lockfile, which an update is expected to fail.
CHECKS := smoke-test ft-test lsp-test lint-test format-test session-test check-lock lint

test: $(CHECKS) check-lockfile ## Full test suite

smoke-test: ## Headless launch exits 0 with zero stderr
	@out=$$($(NVIM) -c "qa!" 2>&1); rc=$$?; \
	if [ $$rc -ne 0 ]; then echo "FAIL smoke-test: exit $$rc"; echo "$$out"; exit 1; fi; \
	if [ -n "$$out" ]; then echo "FAIL smoke-test: stderr non-empty"; echo "$$out"; exit 1; fi; \
	echo "ok   smoke-test"

ft-test: ## Filetype detection (helm chart layout)
	@$(NVIM) -u NONE -c "luafile test/ft_detect.lua" -c "qa"

lsp-test: ## LSP attach per fixture (skips when binary missing)
	@$(NVIM) -c "luafile test/lsp_test.lua" -c "qa"

lint-test: ## nvim-lint per fixture (skips when linter binary missing)
	@$(NVIM) -c "luafile test/lint_test.lua" -c "qa"

session-test: ## Session restore with neo-tree open (no E95 from the saved tree buffer)
	@$(NVIM) -c "luafile test/session_test.lua" -c "qa"

format-test: ## conform per fixture (skips when formatter binary missing)
	@$(NVIM) -c "luafile test/format_test.lua" -c "qa"

startup-time: ## Startup time <= $(STARTUP_BUDGET)ms (override with STARTUP_BUDGET=N)
	@$(NVIM) --startuptime $(STARTUP_LOG) -c "qa!"
	@awk '/^[0-9]+\.[0-9]+/ {t=$$1} END {printf "%s\n", t}' $(STARTUP_LOG) | \
	awk -v thr="$(STARTUP_BUDGET)" '{ \
		if ($$1+0 > thr+0) { printf "FAIL startup-time: %sms > %sms\n", $$1, thr; exit 1 } \
		printf "ok   startup-time: %sms <= %sms\n", $$1, thr \
	}'

check-lock: ## mason-lock.json holds exactly the declared mason packages
	@$(NVIM) -c "MasonLockCheck" -c "qa" && echo "ok   check-lock"

check-lockfile: ## Both lockfiles match HEAD (no side-effect bumps)
	@git diff --quiet lazy-lock.json mason-lock.json || { \
		echo "FAIL check-lockfile: drift detected"; \
		git diff --stat lazy-lock.json mason-lock.json; exit 1; }
	@echo "ok   check-lockfile"

lint: ## stylua --check
	@$(STYLUA) --check $(LUA_FILES)
	@echo "ok   lint"

fmt: ## stylua format
	@$(STYLUA) $(LUA_FILES)

health: ## :checkhealth -- fail on ERROR, report WARNING
	@out=$$($(NVIM) -c "checkhealth" -c "qa!" 2>&1); \
	echo "$$out" | grep -E "(ERROR|WARN|❌|⚠️)" || true; \
	if echo "$$out" | grep -qE "(ERROR|❌)"; then \
		echo "FAIL health: errors above"; exit 1; \
	fi; \
	echo "ok   health"

# :Lazy! restore only. Missing plugins are already cloned at their locked
# commits by lazy's startup auto-install (install.missing passes
# lockfile=true). Anything else here would be worse than useless: every lazy
# operation ends by snapshotting on-disk state into lazy-lock.json, so a
# preceding :Lazy! install promotes any drifted checkout into the lockfile
# before restore gets to read it.
bootstrap: ## Install plugins + mason packages + metals jars at locked versions; remove plugins no longer in the spec
	@$(NVIM) "+Lazy! restore" "+Lazy! clean" +qa
	@$(NVIM) -c "BootstrapTools" -c "qa" && echo
	@$(MAKE) --no-print-directory check-lockfile

update: ## Update plugins (ex-quarantine) + mason packages, then test; commit the lock diff
	@$(NVIM) -c "UpdateAll" -c "qa"
	@$(MAKE) --no-print-directory $(CHECKS)
	@git --no-pager diff --stat lazy-lock.json mason-lock.json

update-one: ## Update one plugin (quarantine path): make update-one P=<name>
	@test -n "$(P)" || { echo "usage: make update-one P=<plugin>"; exit 1; }
	@git diff --quiet HEAD -- lazy-lock.json || { echo "FAIL update-one: lazy-lock.json differs from HEAD; commit or revert it first"; exit 1; }
	@grep -q -F '  "$(P)": ' lazy-lock.json || { echo "FAIL update-one: $(P) is not in lazy-lock.json"; exit 1; }
	@# lazy rewrites every entry from what is on disk, so a plugin drifted from its
	@# pin would be recorded too. Rebuild the file from HEAD and take only P's entry,
	@# on failure as well; a failed update leaves the HEAD file.
	@status=0; $(NVIM) -c "LazyUpdateOne $(P)" -c "qa" || status=$$?; \
	new=$$(grep -F '  "$(P)": ' lazy-lock.json || true); \
	[ $$status -eq 0 ] && [ -n "$$new" ] || { new=; status=1; }; \
	git show HEAD:lazy-lock.json | NEW="$$new" awk -v p='  "$(P)": ' ' \
		index($$0, p) == 1 && ENVIRON["NEW"] != "" { n = ENVIRON["NEW"]; sub(/,$$/, "", n); \
			print n (/,$$/ ? "," : ""); next } { print }' >lazy-lock.json.tmp && \
	mv lazy-lock.json.tmp lazy-lock.json; \
	if [ $$status -ne 0 ]; then echo "FAIL update-one: lazy update of $(P) failed"; exit 1; fi
	@$(MAKE) --no-print-directory $(CHECKS)
	@git --no-pager diff --stat lazy-lock.json

.PHONY: help test smoke-test ft-test lsp-test startup-time check-lockfile \
	lint fmt health bootstrap update update-one check-lock
