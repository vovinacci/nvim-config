# nvim-config

Personal Neovim configuration built on
[lazy.nvim](https://github.com/folke/lazy.nvim). IDE-refugee defaults
(JetBrains / VSCode parity where it does not cost meaningful editor
quality), aggressive lazy-loading, opinionated keymaps, OSC52
clipboard for SSH, no surprises.

Design rationale and architectural decisions live in
[docs/DESIGN.md](docs/DESIGN.md). This README is the operational guide.

## Install

The repo is a self-contained nvim configuration. Install = clone the
source somewhere in your dev tree, then symlink that path into XDG
config (`$XDG_CONFIG_HOME/nvim`, default `~/.config/nvim`). nvim
picks it up natively from there.

No `install.sh` ships in this repo on purpose: orchestration (clone +
symlink + backup of pre-existing config + Brewfile) belongs in
[vovinacci/dotfiles](https://github.com/vovinacci/dotfiles). This
README documents the contract; dotfiles' bootstrap script implements
it.

### Manual install

```sh
# 1. Pick a source location (default below; override with WORKSPACE=...).
WORKSPACE="${WORKSPACE:-$HOME/src/vovinacci}"
git clone https://github.com/vovinacci/nvim-config.git "$WORKSPACE/nvim-config"

# 2. Back up any pre-existing config, then symlink.
TARGET="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
[ -e "$TARGET" ] && [ ! -L "$TARGET" ] && \
  mv "$TARGET" "$TARGET.bak.$(date +%Y%m%d%H%M%S)"
ln -s "$WORKSPACE/nvim-config" "$TARGET"

# 3. Launch -- lazy.nvim bootstraps and installs all pinned plugins.
nvim
```

After the first launch, run `:BootstrapTools` (or `make bootstrap`)
once to install every mason package, LSP server, and metals jars.

### Coexisting with another nvim config (NVIM_APPNAME)

To run this config side-by-side with another (LazyVim, kickstart,
etc.) without disturbing `~/.config/nvim`:

```sh
ln -s "$WORKSPACE/nvim-config" ~/.config/nvim-vovinacci
alias nv='NVIM_APPNAME=nvim-vovinacci nvim'
```

`nv` runs this config from `~/.config/nvim-vovinacci`; bare `nvim`
keeps using whatever lives at `~/.config/nvim`. Data and cache dirs
are split the same way (`~/.local/share/nvim-vovinacci`,
`~/.cache/nvim-vovinacci`), so plugin state never collides.

### System dependencies

| Tool                 | Used by                                            |
|----------------------|----------------------------------------------------|
| `tree-sitter`        | nvim-treesitter parser builds                      |
| `fzf`                | fzf-lua                                            |
| `ripgrep`            | fzf-lua live grep                                  |
| `fd`                 | fzf-lua file scan, projects                        |
| JDK 11+              | nvim-metals (Scala LSP runtime)                    |
| `coursier`           | nvim-metals `:MetalsInstall`                       |
| `yamllint`           | nvim-lint (Python tool, needs Python >= 3.10)      |
| `rustup`             | rustaceanvim + rustfmt (conform)                   |
| `lazygit`            | git tool window (`<leader>gg`)                     |
| `terraform` / `tofu` | terraform_fmt (conform), optional                  |

macOS: `brew install tree-sitter-cli fzf ripgrep fd openjdk@21 coursier yamllint rustup lazygit`

System packages are tracked in
[vovinacci/dotfiles](https://github.com/vovinacci/dotfiles); the table
above is the requirements view. Bootstrap a new machine via dotfiles'
Brewfile.

Terraform CLI is HashiCorp BSL since 2023. Choose one:

- `brew install hashicorp/tap/terraform` (HashiCorp Terraform, BSL)
- `brew install opentofu` (OpenTofu, Linux Foundation fork, MPL-2.0)

Either provides the `fmt` subcommand conform invokes.

Why some tools are not in mason: see docs/DESIGN.md "Tool installation
policy".

## Bootstrap and update

| When                                              | Command                  |
|---------------------------------------------------|--------------------------|
| First clone / after editing MASON_TOOLS or SERVERS | `:BootstrapTools` or `make bootstrap` |
| Routine refresh                                   | `:UpdateAll` or `make update` |
| Bump a quarantined plugin                         | `:Lazy update <name>`    |
| Bump system binaries                              | `brew upgrade <name>`    |

Quarantined plugins (per docs/DESIGN.md): `nvim-metals`,
`rustaceanvim`, `blink.cmp`, `mason.nvim`, `mason-lspconfig.nvim`.
`:UpdateAll` skips them automatically; bump one per commit so
regressions bisect.

Lockfiles (commit alongside source):

- `lazy-lock.json` — plugin pins, managed by lazy.nvim.
- `mason-lock.json` — mason package pins, managed by mason-lock.nvim.

## Per-machine config

`lua/config/local.lua` is gitignored. Copy from
`lua/config/local.lua.example` and set machine-specific values
(currently `vim.g.project_roots` for `<leader>fp`).

## Keymaps

`<space>` is leader. `<leader>` then wait — which-key shows the menu.

Highlights:

| Key                       | Action                                  |
|---------------------------|-----------------------------------------|
| `<leader>e`               | Toggle neo-tree (reveal real files)     |
| `<leader><space>` / `<leader>,` / `<leader>/` | Files / buffers / live grep (aliases) |
| `<leader>ff`              | Find files (fzf-lua)                    |
| `<leader>fg`              | Live grep                               |
| `<leader>fb`              | Buffers                                 |
| `<leader>fp`              | Project picker                          |
| `<leader>bd`              | Delete buffer (keeps split)             |
| `<leader>bo`              | Close other buffers                     |
| `<leader>bl` / `br` / `bD` | Close to left / right / all            |
| `<leader>bp` / `bP` / `bX` | Pin / pick / pick-close                |
| `<leader>bn`              | New buffer                              |
| `<leader>1` .. `<leader>9` | Jump to buffer N by position           |
| `<S-h>` / `<S-l>`         | Prev / next buffer (no leader)          |
| `<C-\>`                   | Toggle terminal (default: bottom)       |
| `<leader>tt`              | Toggle terminal                         |
| `<leader>tb` / `tf` / `tv` | Bottom / float / vertical terminal     |
| `<leader>ts`              | sbt shell (persistent REPL)             |
| `<leader>gg`              | lazygit floating TUI                    |
| `<leader>gs` / `gr`       | Stage / reset hunk                      |
| `<leader>gp` / `gb` / `gB` | Preview hunk / blame line / toggle blame |
| `<leader>gd` / `gD`       | Diff this / diff this against parent    |
| `]h` / `[h`               | Next / prev hunk                        |
| `<leader>xx` / `xd`       | Trouble: workspace / buffer diagnostics |
| `<leader>xs` / `xr`       | Trouble: symbols / LSP refs             |
| `<leader>xq` / `xl`       | Trouble: quickfix / loclist             |
| `<leader>qs` / `ql` / `qS` | Session: load cwd / load last / select |
| `<leader>qd`              | Session: stop saving                    |
| `<leader>db` / `dB`       | DAP: toggle / conditional breakpoint    |
| `<leader>dc` / `dt`       | DAP: continue / terminate               |
| `<leader>di` / `do` / `dO` | DAP: step into / over / out            |
| `<leader>dr` / `dl`       | DAP: open REPL / run last               |
| `<leader>du`              | DAP: toggle dap-ui                      |
| `<leader>dT`              | DAP: debug nearest Go test              |
| `<leader>Tt` / `TT` / `Ta` | Test: nearest / file / project         |
| `<leader>Td`              | Test: debug nearest (DAP)               |
| `<leader>Ts` / `To` / `TO` | Test: summary / output / output panel  |
| `<leader>Tr` / `Tx`       | Test: run last / stop                   |
| `<leader>rr` / `rw` / `rb` | Replace: open / word / buffer-only     |
| visual `<leader>r`        | Replace: selection                      |
| `<C-h/j/k/l>`             | Move between splits + tmux panes        |
| `gz`-prefix               | mini.surround (add/change/delete)       |
| `s`                       | flash.nvim jump                         |

## Tests

```sh
make test    # smoke + ft + lsp + check-lockfile + lint
make help    # enumerate all targets
```

Per-target rationale: docs/DESIGN.md "Testing strategy".

## Troubleshooting

### macOS Terminal.app + `<C-h>`

Apple's Terminal.app delivers `<C-h>` as backspace, breaking the
smart-splits window-nav chord. Use a terminal that distinguishes
`<C-h>` from `<BS>`:

- iTerm2
- WezTerm
- Kitty
- Alacritty
- Ghostty

Or configure your terminal to send `^[[104;5u` for `Ctrl-h` (CSI-u
protocol) and enable CSI-u handling in Neovim.

### Metals first-run banner

If a fresh clone shows `[nvim-metals] You can do this using
:MetalsInstall`, run that command once interactively from a `.scala`
buffer. Metals downloads its jars via coursier into
`~/Library/Caches/Coursier/` and the banner stops recurring. The
nvim-metals API needs a primed config cache (only `initialize_or_attach`
populates it) which only fires inside a real scala buffer, so this step
is not part of headless `make bootstrap`.

### `:DebugInfo`

Dumps Neovim version, runtime paths, lazy plugin inventory, treesitter
parser status, clipboard provider, terminal env. First port of call
when something looks off.

## License

MIT. See [LICENSE](LICENSE).
