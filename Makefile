.DEFAULT_GOAL := help

NVIM        := nvim --headless
# Exclude test/fixtures: those are intentionally malformed for format-test
# / lint-test verification and would fail stylua --check.
LUA_FILES   := $(shell find lua test -name "*.lua" -not -path "*/fixtures/*" 2>/dev/null)
STARTUP_LOG := /tmp/nvim-startup.log
# Threshold from AGENTS.md "Done checklist". Override with
# STARTUP_BUDGET=N make startup-time.
STARTUP_BUDGET ?= 80
# stylua: prefer system install; fall back to mason's copy so users do
# not need a separate brew install just to run `make lint`.
MASON_BIN := $(HOME)/.local/share/nvim/mason/bin
STYLUA    := $(shell command -v stylua 2>/dev/null || echo $(MASON_BIN)/stylua)

help: ## Show available targets
	@grep -hE '^[a-zA-Z][a-zA-Z0-9_-]*:.*?## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN{FS=":.*?## "} {printf "  %-18s %s\n", $$1, $$2}'

test: smoke-test ft-test lsp-test lint-test format-test check-lockfile lint ## Full test suite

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

format-test: ## conform per fixture (skips when formatter binary missing)
	@$(NVIM) -c "luafile test/format_test.lua" -c "qa"

startup-time: ## Startup time <= $(STARTUP_BUDGET)ms (override with STARTUP_BUDGET=N)
	@$(NVIM) --startuptime $(STARTUP_LOG) -c "qa!"
	@awk '/^[0-9]+\.[0-9]+/ {t=$$1} END {printf "%s\n", t}' $(STARTUP_LOG) | \
	awk -v thr="$(STARTUP_BUDGET)" '{ \
		if ($$1+0 > thr+0) { printf "FAIL startup-time: %sms > %sms\n", $$1, thr; exit 1 } \
		printf "ok   startup-time: %sms <= %sms\n", $$1, thr \
	}'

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

bootstrap: ## Install plugins + mason tools + LSP servers + metals jars
	@$(NVIM) "+Lazy! install" "+Lazy! restore" +qa
	@$(NVIM) -c "BootstrapTools" -c "qa"

update: ## Bulk-update plugins (ex-quarantine) + mason tools
	@$(NVIM) -c "UpdateAll" -c "qa"

.PHONY: help test smoke-test ft-test lsp-test startup-time check-lockfile \
	lint fmt health bootstrap update
