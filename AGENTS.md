# Agent Rules - nvim-config

Inherits personal global rules (`~/.config/agents/personal.md`).
Layered overrides only below. Design rationale lives in
[docs/DESIGN.md](docs/DESIGN.md).

## Stack

NeoVim >= 0.11. Lua. lazy.nvim plugin manager. mason.nvim for LSP /
DAP / formatter / linter installs. Standalone language plugins:
nvim-metals (Scala), rustaceanvim (Rust). Cross-platform: macOS and
Linux.

## Build & Test

`make help` enumerates targets. Most-used:

- `make test` — full suite: smoke + filetype detection + LSP attach +
  lockfile drift + lint.
- `make smoke-test` — headless launch exits 0 with zero stderr.
- `make lsp-test` — per-fixture LSP attach. Skips when the mason
  package is not installed.
- `make startup-time` — asserts cold start <= 80 ms (override via
  `STARTUP_BUDGET=N`).
- `make check-lockfile` — `lazy-lock.json` and `mason-lock.json` match
  HEAD; flags side-effect bumps.
- `make lint` / `make fmt` — stylua --check / format. Prefers system
  stylua, falls back to the mason-installed copy.
- `make bootstrap` — wraps `:BootstrapTools` (mason packages + LSP
  servers + metals jars).
- `make update` — wraps `:UpdateAll` (bulk update non-quarantined
  plugins + mason tools).

## Repo conventions

- Lua style: stylua governs the file via `.stylua.toml`. 2-space
  indent, double quotes, 120 cols, single-line guards collapsed.
- One plugin per file in `lua/plugins/` unless tight group.
- Prefer `opts` over `config` in plugin specs.
- LSP additions must list (a) mason package name, (b) lspconfig name,
  (c) any `on_attach` exception via `LSP_FORMAT_WHITELIST`.
- Lockfile: never bump `lazy-lock.json` or `mason-lock.json` as a
  side effect; only via user-initiated `:Lazy update*` /
  `:MasonInstall*`. Both files ARE committed and ARE NOT in
  `.gitignore`.
- Big-file handler invariants: do not enable LSP / treesitter for
  buffers where `vim.b.big_file == true`.
- Per-machine config: `lua/config/local.lua` (gitignored). Tracked
  template: `lua/config/local.lua.example`. Set `vim.g.*` for
  machine-specific values (project roots, paths, secrets staging).
  Never commit hardcoded org names or absolute user paths into
  tracked Lua.
- AGENTS.md is the single source of truth for AI tool rules. No
  per-tool aliases (CLAUDE.md, .cursor/rules, CONVENTIONS.md, ...);
  tools that do not honor AGENTS.md natively are out of scope.
- Code comments document WHY, not WHAT. Identifiers carry the WHAT.
  No phase numbers, roadmap references, or punch-list IDs in code:
  the design doc is the canonical reference; cross-link by section
  name (e.g. `docs/DESIGN.md "Big-file invariants"`) rather than
  number so renumbering does not rot.

## Quarantine list

Bump these one-per-commit so regressions bisect cleanly:

- `nvim-metals`
- `rustaceanvim`
- `blink.cmp`
- `mason.nvim`
- `mason-lspconfig.nvim`

`:UpdateAll` filters them out. Use `:Lazy update <name>` instead.

## Done checklist

- `make test` green
- `:checkhealth` (via `make health`) surfaces no new ERROR / WARNING
- Startup time within budget: 80 ms local, 200 ms CI macOS, 150 ms
  CI Linux

## Rejected Findings

(none yet)
