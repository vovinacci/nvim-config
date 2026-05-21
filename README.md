# nvim-config

Personal Neovim configuration. From-scratch on
[lazy.nvim](https://github.com/folke/lazy.nvim). IntelliJ refugee
defaults: aggressive lazy-loading, opinionated keymaps, OSC52 clipboard
for SSH, no surprises.

## Status

Phase 4 complete -- helm ftplugin, nvim-metals (Scala), rustaceanvim
(Rust), and mason-tool-installer / mason-lock infra shipped.

Shipped:

- Catppuccin (mocha)
- nvim-treesitter (`main` branch) with textobjects + context
- which-key, mini.pairs, mini.surround, Comment, indent-blankline,
  flash, todo-comments, illuminate, dressing, yanky
- lualine, bufferline, devicons, dropbar, nvim-ufo
- smart-splits (tmux-aware window nav)
- neo-tree (filetree, dir-launch hijack)
- fzf-lua (files, grep, buffers, projects, diagnostics)
- toggleterm (float / horizontal / vertical)
- Big-file handler (>1MB disables treesitter / LSP / indent-guides)
- LSP: mason + mason-lspconfig (v2 API) + lspconfig + fidget +
  outline.nvim. Servers: lua_ls, gopls, yamlls, jsonls, bashls,
  terraformls, dockerls, taplo. Inlay hints for go/lua/rust/scala.
- Completion: blink.cmp + LuaSnip + friendly-snippets
- Formatting: conform.nvim (stylua, gofumpt+goimports, shfmt,
  prettier, terraform_fmt). LSP-side formatting disabled.
- Linting: nvim-lint (shellcheck, yamllint, hadolint, golangcilint,
  tflint)
- Schemastore: lazy-loaded for jsonls + yamlls
- Helm filetype detection: `*.tpl` and `<chart>/templates/**/*.yaml`
  with `Chart.yaml` at chart root resolve to `helm`; values.yaml
  stays `yaml`.
- Scala via nvim-metals (standalone, ft-gated on scala/sbt/java).
  scalafmt invoked by metals natively when .scalafmt.conf present.
- Rust via rustaceanvim (standalone, ft-gated on rust). rust-analyzer
  via mason; rustfmt invoked by conform (rustup toolchain).
- mason-tool-installer + mason-lock auto-install / version-lock every
  non-LSP mason package on first launch.
- :BootstrapTools installs everything (mason tools + LSP servers +
  metals jars) in one shot. :UpdateAll bulk-refreshes ex-quarantine.

## Install

```sh
git clone https://github.com/vovinacci/nvim-config.git ~/src/vovinacci/nvim-config
ln -s ~/src/vovinacci/nvim-config ~/.config/nvim
nvim
```

First launch bootstraps lazy.nvim and installs all plugins.

### System dependencies

| Tool             | Used by                            |
|------------------|------------------------------------|
| `tree-sitter`    | nvim-treesitter parser builds      |
| `fzf`            | fzf-lua                            |
| `ripgrep`        | fzf-lua live grep                  |
| `fd`             | fzf-lua file scan, projects        |
| JDK 11+          | nvim-metals (Scala LSP runtime)    |
| `coursier`       | nvim-metals' :MetalsInstall uses it to fetch metals jars |
| `yamllint`       | nvim-lint (Python tool, needs Python >= 3.10) |
| `rustup` (incl. `rustfmt` component) | rustaceanvim formatter (conform invokes rustfmt) |
| `terraform` / `tofu` | terraform_fmt (conform), optional |

macOS: `brew install tree-sitter-cli fzf ripgrep fd openjdk@21 coursier yamllint`

System packages are tracked by [vovinacci/dotfiles](https://github.com/vovinacci/dotfiles);
this list is the requirements view. Bootstrap a new machine via
dotfiles' Brewfile, not via this README.

Terraform CLI is HashiCorp BSL since 2023. Choose one:

- `brew install hashicorp/tap/terraform` (HashiCorp Terraform, BSL)
- `brew install opentofu` (OpenTofu, Linux Foundation fork, MPL-2.0)

Either provides the `*fmt` subcommand conform uses.

Mason packages (formatters, native-binary linters) auto-install on
first nvim launch via mason-tool-installer. LSP servers auto-install
via mason-lspconfig. No manual `:MasonInstall` step needed.

### Tool installation policy

Boundary between mason-owned and system-owned tools:

- **Mason owns** self-contained native binaries with no runtime
  dependency on a system interpreter: stylua, gofumpt, goimports,
  shfmt, prettier, shellcheck, hadolint, golangci-lint, tflint,
  rust-analyzer, plus all LSP servers in `SERVERS`
  (lua/plugins/lsp.lua).
- **System owns** tools that depend on a runtime mason cannot
  reliably manage across versions: yamllint (Python >= 3.10),
  coursier + metals (JVM), rustfmt (rustup component, ships with
  toolchain), tree-sitter / fzf / ripgrep / fd / terraform (curated
  brew formulae).

Rule of thumb: if mason's installer fails because of an interpreter /
SDK / runtime mismatch, that tool moves to the system side.

## Bootstrap / update

Two user commands cover the common cases. AGENTS.md quarantine list
overrides bulk plugin updates: bump those one-per-commit so
regressions bisect.

| When                          | Command                          |
|-------------------------------|----------------------------------|
| First clone / after editing MASON_TOOLS or SERVERS | `:BootstrapTools` |
| Routine refresh               | `:UpdateAll`                     |
| Bump quarantined plugin       | `:Lazy update <name>`            |
| Bump system binaries          | `brew upgrade <name>`            |

Quarantined plugins (per AGENTS.md): `nvim-metals`, `rustaceanvim`,
`blink.cmp`, `mason.nvim`, `mason-lspconfig.nvim`. `:UpdateAll` skips
them automatically.

Lockfiles (commit alongside source):

- `lazy-lock.json` -- plugin pins, managed by lazy.nvim.
- `mason-lock.json` -- mason package pins, managed by mason-lock.nvim.
  Auto-updates on `:MasonInstall*` / `:MasonUpdate`.

## Per-machine config

`lua/config/local.lua` is gitignored. Copy from
`lua/config/local.lua.example` and set machine-specific values
(currently: `vim.g.project_roots` for `<leader>fp`).

## Keymaps

`<space>` is leader. `<leader>` then wait -- which-key shows the menu.

Highlights:

| Key            | Action                              |
|----------------|-------------------------------------|
| `<leader>e`    | Toggle neo-tree (reveal real files) |
| `<leader>ff`   | Find files (fzf-lua)                |
| `<leader>fg`   | Live grep                           |
| `<leader>fb`   | Buffers                             |
| `<leader>fp`   | Project picker                      |
| `<leader>bd`   | Delete buffer (keeps split)         |
| `<leader>bp`/`bn` | Prev / next buffer               |
| `<S-h>`/`<S-l>` | Prev / next buffer (no leader)     |
| `<C-\>`        | Toggle terminal (default: bottom)   |
| `<leader>tt`   | Toggle terminal                     |
| `<leader>tb`/`tf`/`tv` | Bottom / float / vertical term |
| `<leader>ts`   | sbt shell (persistent REPL)         |
| `<C-h/j/k/l>`  | Move between splits + tmux panes    |
| `gz`-prefix    | mini.surround (add/change/delete)   |
| `s`            | flash.nvim jump                     |

## Debugging

`:DebugInfo` -- dumps Neovim version, runtime paths, lazy plugin
inventory, treesitter parser status, clipboard provider, terminal env.
First port of call when something looks off.

## Contributing

See `CONTRIBUTING.md`. Personal config; PRs welcome but no guarantee
they land.

## License

MIT. See `LICENSE`.
