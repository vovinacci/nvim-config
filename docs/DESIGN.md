# Design

This document captures the *why* behind structural decisions in this
configuration. The *what* lives in the code; this file exists so a
future reader (including future-me) does not have to re-derive the
invariants from a diff.

The audience is: someone who knows Neovim and Lua, has read the
README, and is about to change something non-trivial.

## Goals

1. **IDE-refugee defaults.** Target user is migrating from JetBrains /
   VSCode. Where the editor mode and the IDE expectation diverge, the
   IDE expectation wins unless there is a concrete cost. Examples:
   terminal panes auto-enter Terminal mode on focus; bottom-dock
   terminal as default; mouse navigation is supported.
2. **Fast startup.** Budget: 80 ms cold start on local hardware
   (`make startup-time`). Everything that can be lazy-loaded is.
3. **Reproducible across machines.** Plugin commits pinned via
   `lazy-lock.json`; mason package versions pinned via
   `mason-lock.json`. Both committed.
4. **Linux.** The hosts run NixOS; CI runs Ubuntu. No assumptions about specific
   paths beyond `~/.config/nvim`, `~/.local/share/nvim`,
   `~/.local/state/nvim`.
5. **Small, owned surface.** Each plugin lives in its own file under
   `lua/plugins/`. Plugins that change behavior in non-obvious ways
   carry a comment block explaining *why*, not *what*.

## Module layout

```
init.lua                # entry: requires config.* in order
lua/
  config/
    options.lua         # vim.opt.* (one-time settings)
    filetypes.lua       # custom ft detection (helm chart-root walk)
    lazy.lua            # lazy.nvim bootstrap + spec registration
    keymaps.lua         # global keymaps (non-plugin)
    autocmds.lua        # global autocmds (yank-highlight, big-file,
                        # terminal auto-insert, AUX auto-quit)
    commands.lua        # :BootstrapTools, :UpdateAll, :MasonLock*
    packages.lua        # SERVERS + MASON_TOOLS (declared set)
    mason_lock.lua      # mason-lock.json: restore, update, check
    debug.lua           # :DebugInfo for triage
    local.lua           # per-machine settings (gitignored,
                        # template in local.lua.example)
  plugins/              # one plugin (or tight group) per file
  util/                 # small helpers re-used across plugins
ftplugin/<ft>.lua       # per-filetype settings (helm only so far)
test/
  fixtures/<lang>/      # tiny realistic source files
  ft_detect.lua         # filetype-detection smoke
  lsp_test.lua          # per-fixture LSP attach
Makefile                # smoke / ft / lsp / lint / startup-time / etc.
.stylua.toml            # codifies in-repo lua style
lazy-lock.json          # plugin pins (lazy.nvim)
mason-lock.json         # mason package pins (lua/config/mason_lock.lua)
```

`init.lua` order is load-bearing: `options` and `filetypes` precede
`lazy` because the latter triggers `BufRead*` on already-named buffers
when invoked from the command line, and the autocmds those plugins
register need the filetypes already known.

## Lazy-loading discipline

Default to lazy. A plugin is `event = "VeryLazy"` or stricter unless
it materially affects pre-render UX (colorscheme, lualine,
bufferline). Triggers used, in order of precedence:

- `ft` — language-specific plugins (nvim-metals, rustaceanvim, helm
  ftplugin).
- `cmd` — plugins exposed only via an ex-command (mason UI itself).
- `keys` — plugins user invokes by chord (toggleterm, fzf-lua entry
  points, mini.surround).
- `event = "BufReadPre" / "BufNewFile"` — plugins that need to be
  present whenever a file buffer exists (mason-lspconfig, conform,
  nvim-lint).
- `event = "VeryLazy"` — UI plugins that can be deferred past first
  paint (which-key, smart-splits).
- `lazy = false` — only the colorscheme and lazy.nvim itself.

## Bootstrap / update workflow

One rule drives the design: **a lockfile changes only when you ask for
an update.** Starting nvim, opening a file and `make bootstrap` never
write `lazy-lock.json` or `mason-lock.json`, so a fresh machine
reproduces the committed state instead of drifting from it.

| Command | Does | Writes lockfiles |
|---|---|---|
| `make bootstrap` | `:Lazy! restore` and `:Lazy! clean` (drops plugins no longer in the spec), then `:BootstrapTools`, then `check-lockfile` | no |
| `:BootstrapTools` | every mason package at its locked version (reinstalls a package at any other version), then metals jars | no |
| first file opened or Mason command (UI only) | installs locked mason packages that are missing; leaves a hand-installed version alone | no |
| `make update` | `:UpdateAll`, then every check except `check-lockfile`; prints the lockfile diff to commit | yes |
| `:UpdateAll` | bulk `:Lazy update` minus the quarantine list, every declared mason package to latest; headless, exits non-zero when a plugin or package fails | yes |
| `make update-one P=<plugin>` | `:LazyUpdateOne <plugin>`, the path for quarantined plugins; needs `lazy-lock.json` equal to HEAD and `<plugin>` in it; writes HEAD's file with only that entry replaced, so a drifted plugin on disk never reaches the lock, and leaves HEAD's file when the update fails; then the same checks | yes |
| `:MasonLockRestore` / `:MasonLockUpdate` / `:MasonLockCheck` | the mason half of the above, on its own | update only |

`lua/config/mason_lock.lua` owns the mason half. The declared set is
`MASON_TOOLS` plus the mason packages behind `SERVERS`, both in
`lua/config/packages.lua`; `make check-lock` fails when
`mason-lock.json` holds anything else. In headless runs the commands
block until every install has finished and exit non-zero on failure.

mason-lock.nvim and mason-tool-installer.nvim were dropped for this:
the first wrote every installed package into the lockfile on every
install event, the second installed the latest version on startup.

### Quarantine list

`QUARANTINE` in `lua/config/commands.lua` is the only copy of the list.
`:UpdateAll` skips those plugins; bump each with `make update-one` in
its own commit so a regression bisects to one plugin. A plugin belongs
there when its breakage is costly or silent: a language stack (metals,
rustaceanvim), completion (blink.cmp), or the mason layer whose registry
and name mappings have broken installs before.

## Tool installation policy

Two install backends, one policy boundary:

- **Mason owns** self-contained native binaries with no runtime
  dependency on a system interpreter. Examples: stylua, gofumpt,
  goimports, shfmt, prettier (mason bundles node), shellcheck,
  hadolint, golangci-lint, tflint, rust-analyzer, plus every LSP
  server in `SERVERS`.
- **System owns** tools that depend on a runtime mason cannot
  reliably manage across versions. Examples: yamllint (Python >=
  3.10), coursier + metals jars (JVM), rustfmt (rustup component),
  tree-sitter / fzf / ripgrep / fd / terraform (nixos-config
  packages).

Rule of thumb: if mason's installer fails because of an interpreter /
SDK / runtime mismatch, that tool moves system-side. System packages
are installed by
[dotfiles](https://github.com/vovinacci/dotfiles) repo; this README
documents the *requirements* view only.

### Lockfiles

- `lazy-lock.json`: plugin commits, written by lazy.nvim on
  `:Lazy update`.
- `mason-lock.json`: mason package versions, written only by
  `lua/config/mason_lock.lua` on `:MasonLockUpdate` / `:UpdateAll`.

Both are committed with the change that needed them. Side-effect bumps
are not permitted: when `:Lazy install` of a new plugin re-resolves
unrelated branch tips, restore the lockfile and add the single new
entry by hand.

## LSP setup

Two attach paths share one `on_attach` and one capabilities pipeline:

1. **Standard servers** in `SERVERS` (lua/config/packages.lua):
   installed from `mason-lock.json` like every mason package (see
   "Bootstrap / update workflow"). Each entry is a full lspconfig setup
   table (settings, filetypes, etc.). mason-lspconfig translates
   lspconfig names to mason package names.
2. **Standalone plugins** — nvim-metals (Scala), rustaceanvim (Rust).
   These own their own attach flow, so their server keys are NOT
   added to `SERVERS`; either-or, never both. They still benefit from
   the shared `on_attach` because we register it globally via a
   `LspAttach` autocmd in lua/plugins/lsp.lua.

### Capabilities

`blink.cmp` provides an enriched LSP capabilities table. Both attach
paths pull it in via `pcall(require, "blink.cmp")` so removing the
completion plugin downgrades to plain LSP capabilities without
breaking anything.

### Formatting policy

conform.nvim is the single formatter source of truth. `on_attach`
sets `documentFormattingProvider = false` on every attaching client,
so LSP-side formatting never wins a race with conform.

The only exception is `LSP_FORMAT_WHITELIST` (currently `metals`).
Metals invokes scalafmt natively when `.scalafmt.conf` is present in
the project, and scalafmt has no mason package, so giving it back to
the LSP client is the path of least resistance.

### Inlay hints

Enabled per-filetype via `INLAY_HINT_FILETYPES` (go, lua, rust, scala).
Toggled per-buffer via `<leader>lh`.

### Document highlight

CursorHold-driven LSP document highlight is enabled when the client
supports it. Augroup is bufnr-scoped so it tears down with the buffer.

## Linting

nvim-lint, fired on `BufReadPost` / `BufWritePost` / `InsertLeave`.
Filetype -> linters mapping in lua/plugins/linting.lua. Big-file
buffers (`vim.b.big_file == true`) are skipped.

Missing-binary behavior: nvim-lint logs once via `vim.notify` and
silently skips the filetype. No stack trace, no editor disruption.

## Completion

blink.cmp + LuaSnip + friendly-snippets. Sources: `lsp`, `path`,
`snippets`, `buffer`. Snippet engine is LuaSnip (not blink's
built-in) because that is the most-supported pipeline upstream and
plays nicely with friendly-snippets.

## Big-file invariants

Files larger than 1 MB get `vim.b.big_file = true` in BufReadPre, then:

- treesitter stopped for that buffer.
- LspAttach autocmd stops the client immediately.
- `foldmethod = "manual"`, `spell = false`.
- indent-blankline and vim-illuminate paused.

Other plugins (conform, nvim-lint) check `vim.b.big_file` themselves
and bail.

The 1 MB threshold is arbitrary but matches the empirical point where
treesitter incremental parsing starts to drop frames.

## Terminal usability

Terminal buffers default to IDE-refugee semantics, not vim purist:

- `TermOpen / BufEnter / WinEnter` autocmd enters Terminal mode
  whenever a `term://*` buffer gets focus. Click-pane or
  `<C-h/j/k/l>` -nav lands shell-ready.
- toggleterm has `persist_mode = false` and `start_in_insert = true`
  so re-toggling does not leave the buffer in Normal mode.
- smart-splits' window-nav chords (`<C-h/j/k/l>`) are registered in
  mode `{ "n", "t" }` so leaving a terminal pane uses the same chord
  as splits — no manual `<C-\\><C-n>` escape dance.
- Default direction is `horizontal` (bottom dock), matching
  JetBrains / VSCode. `<leader>tf` and `<leader>tv` switch to float
  and vertical respectively.

Trade-off: shell-side TUI apps that bind `<C-h/j/k/l>` (htop, nested
vim) no longer receive them inside Neovim's embedded terminal. tmux
usually owns those keys at the next layer up.

To scroll/yank terminal output: `<esc><esc>` (toggleterm) or
`<C-\\><C-n>`. The next `WinEnter` will re-insert.

Mouse-wheel scroll in Terminal mode is mapped to `<Nop>` in
lua/config/keymaps.lua. Default Neovim behaviour treats wheel events
as Normal-mode viewport scroll, which silently flips the buffer mode
and steals the next keystroke from the shell -- jarring inside a
live REPL. With the no-op, mode stays sticky; scrollback is reachable
via the explicit `<esc><esc>` escape.

## Dedicated REPL terminals

`lua/util/dedicated_terms.lua` memoises toggleterm `Terminal:new`
instances by name. The sbt-shell binding at `<leader>ts` uses it so
toggling the sbt REPL in and out preserves the shell process and
scrollback. Pattern extends to future REPLs (node, python) by
appending a key binding in terminal.lua.

## AUX buffer auto-quit

Goal: a single `:q` on the last editing window should exit nvim even
when the rest of the tab is just neo-tree / quickfix / help / outline
or an empty no-name buffer. Modified buffers always abort the check
so `:wa` is required.

Triggers used:

- `QuitPre` (fires before window closes) — predicts post-close state
  by excluding the current window from the count.
- `BufDelete` (fires after buffer is gone) — schedules the check so
  window state settles after `<leader>bd`'s `enew` fallback.

Explicitly NOT used: `WinClosed`. Plugin internals (neo-tree open,
fzf-lua dismiss) fire it routinely and would cause spurious exits.

`AUX_FT` table enumerates accepted aux filetypes. Extend the table to
add a new aux plugin to the policy.

`launched_with_dir` short-circuits the BufDelete handler when nvim
was invoked as `nvim <dir>` — a directory launch should land in
neo-tree, not exit on the netrw-hijack buffer's deletion.

## Filetype detection extensions

`lua/config/filetypes.lua` extends `vim.filetype.add`. Currently:

- `*.tpl` -> `helm` unconditional.
- `<chart>/templates/**/*.{yaml,yml}` where `Chart.yaml` lives at
  chart root -> `helm`. The walk-up stops at the chart root or `/`.
- Everything else stays vanilla.

`values.yaml` and other non-template yaml stays `yaml` so
schemastore + yamllint continue to apply.

Adding a new custom detection: extend `M.setup()` in
`lua/config/filetypes.lua` and add a fixture under
`test/fixtures/<lang>/` plus an entry in `test/ft_detect.lua`.

## Per-machine config

`lua/config/local.lua` is gitignored. Template:
`lua/config/local.lua.example`. Hosts machine-specific values
(currently `vim.g.project_roots` for the fzf-lua project picker).

The top-level `init.lua` does `pcall(require, "config.local")` so a
missing file is harmless.

## Testing strategy

`make test` runs every check below; `make help` lists them. Each target
is self-contained and runnable individually, and tests the checkout it
runs in, not `~/.config/nvim` (the Makefile's `TEST_XDG`).

- **smoke-test** asserts headless nvim startup is silent (exit 0,
  empty stderr). Catches plugin load regressions.
- **ft-test** opens helm fixtures and asserts filetype.match returns
  the expected ft.
- **lsp-test** opens one fixture per `SERVERS` entry, waits for the
  client to attach. Skips when the corresponding mason package is
  not installed (so a fresh clone passes after `make bootstrap`).
- **session-test** restores a session saved with neo-tree open and
  asserts the tree reopens without E95: `:mksession` saves the tree
  buffer's name, and `lua/plugins/session.lua` must wipe that
  placeholder before `Neotree show`.
- **check-lock** asserts `mason-lock.json` holds exactly the declared
  mason packages.
- **check-lockfile** asserts `lazy-lock.json` and `mason-lock.json`
  match HEAD; catches side-effect bumps.
- **lint** runs stylua --check, preferring system stylua and falling
  back to the mason-installed copy.

- **lint-test** and **format-test** run nvim-lint and conform per
  fixture; each skips when its binary is missing.

Standalone-plugin LSP attach (metals,
rustaceanvim) intentionally not in lsp-test: they need external SDKs
(JDK, rustup) that may be absent on CI.

## Style

stylua governs all lua files (.stylua.toml in repo root):

- 2-space indent, double quotes, column width 120.
- `collapse_simple_statement = "Always"` — matches the project's
  preference for compact guards (`if x then return end`).
- `make fmt` formats, `make lint` checks.

Code comments document **why**, not **what**. Identifiers carry the
*what*. If a reader can read the code and understand intent, the
comment is noise. If there is a non-obvious constraint, surprising
constant, workaround for an upstream bug, or a deliberate departure
from convention — that is what comments are for.
