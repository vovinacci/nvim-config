# Contributing

Personal nvim configuration. PRs welcome but no guarantee they land
— if you want to use these patterns in your own config, fork.

For agent / AI tool rules, see [AGENTS.md](AGENTS.md). For design
rationale, see [docs/DESIGN.md](docs/DESIGN.md). This file covers the
PR workflow.

## Before opening a PR

1. **Read [AGENTS.md](AGENTS.md)** — repo conventions and the
   quarantine list.
2. **`make test` green** — smoke + ft + lsp + lint-test +
   format-test + check-lockfile + lint, all ok.
3. **`make startup-time`** within budget (80 ms local).
4. **`make health`** surfaces no new ERROR.

CI ([.github/workflows/test.yml](.github/workflows/test.yml)) runs
the same targets on every push and PR across a macOS + Linux
matrix. Local runs should still pass before opening the PR — CI is
a backstop, not a substitute.

## Commit conventions

- [Conventional Commits](https://www.conventionalcommits.org/):
  `feat:`, `fix:`, `refactor:`, `chore:`, `docs:`, `test:`, scoped
  where useful (`feat(scala):`, `fix(commands):`, ...).
- Subject ≤ 70 chars. Body explains *why*, not *what*; reference
  related sections in `docs/DESIGN.md` by name, not number.
- One quarantined plugin per commit (`nvim-metals`, `rustaceanvim`,
  `blink.cmp`, `mason.nvim`, `mason-lspconfig.nvim`) so regressions
  bisect cleanly.
- Never bump `lazy-lock.json` or `mason-lock.json` as a side effect
  of installing a new plugin / package — restore the lockfile and
  add only the new entry by hand if lazy.nvim or mason re-resolves
  unrelated pins.
- No co-author trailers unless explicitly requested.

## Style

- stylua enforces `.stylua.toml` (2-space, 120 cols, double quotes,
  `collapse_simple_statement = "Always"`). Run `make fmt` before
  committing, `make lint` to verify.
- Code comments document **why**, not **what** — identifiers carry
  the *what*. No phase numbers, no punch-list IDs, no roadmap
  references; cross-link by `docs/DESIGN.md "<section name>"`.

## Adding a plugin

- One plugin per file in `lua/plugins/` unless tightly grouped.
- Prefer `opts = {}` over `config = function()`; use `config` only
  when you need a setup step lazy.nvim's `opts` cannot express.
- Lazy-load triggers, in order of preference: `ft` > `cmd` > `keys`
  > `event = "BufReadPre"` / `"BufNewFile"` > `event = "VeryLazy"`
  > `lazy = false` (last resort).
- If the plugin lands in the quarantine list, append it to AGENTS.md
  and `lua/config/commands.lua` `QUARANTINE`.

## Adding a mason tool

The boundary between mason-managed and system-managed is
documented in [docs/DESIGN.md "Tool installation
policy"](docs/DESIGN.md#tool-installation-policy). Verify the
target package actually exists in the mason registry before adding:

```sh
nvim --headless -c 'lua local r=require("mason-registry"); \
  r.refresh(function() print(r.has_package("<name>")) vim.cmd("qa!") end)'
```

Native-binary tools → `MASON_TOOLS` in `lua/plugins/lsp.lua`.
Interpreter-dependent tools (Python, JVM, Node packages mason does
not bundle) → system, document in
[docs/INSTALL.md](docs/INSTALL.md) sysdeps table.

After adding a package to `MASON_TOOLS`, install it and refresh the
lockfile -- `mason-lock.json` is the single source of truth that
`make bootstrap` / `:MasonLockRestore` install from, so a package
absent from it will not be installed on a fresh clone:

```vim
:MasonToolsInstall   " installs the new package
:MasonLock           " rewrites mason-lock.json from installed set
```

Commit the `mason-lock.json` diff alongside the `lsp.lua` change.

## Adding an LSP server

- mason-installable LSP: add to `SERVERS` in `lua/plugins/lsp.lua`
  with full lspconfig setup table. `ensure_installed` picks it up
  automatically via mason-lspconfig name translation.
- Standalone plugin (metals / rustaceanvim pattern): own file in
  `lua/plugins/`, attach via `FileType` autocmd, NOT in `SERVERS`.
  The global `LspAttach` autocmd in `lsp.lua` applies the shared
  `on_attach` regardless.
- If the server owns its own formatter (and conform cannot drive
  it from mason), whitelist via `LSP_FORMAT_WHITELIST` in
  `lsp.lua`.
- Add a fixture under `test/fixtures/<lang>/sample.<ext>` and a
  case to `test/lsp_test.lua`.

## Adding a formatter / linter fixture

- Formatter: known-bad sample under `test/fixtures/bad-fmt/` + case
  in `test/format_test.lua`.
- Linter: known-bad sample under `test/fixtures/bad/` + case in
  `test/lint_test.lua`.

## Updating a plugin

- Bulk: `:UpdateAll` (skips quarantine) or `make update`.
- Single: `:Lazy update <name>` — required for quarantined plugins,
  one per commit.
- Always commit the resulting `lazy-lock.json` / `mason-lock.json`
  diff alongside any code change that depends on it.

## Rejected Findings

Patterns or suggestions previously evaluated and rejected for this
config. Format: `finding -- reason`. Future agents should read this
before re-proposing them.

(none yet)
