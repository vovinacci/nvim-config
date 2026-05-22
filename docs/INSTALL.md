# Install, bootstrap, update, uninstall

Operational guide for getting this config onto a machine, keeping it
fresh, and tearing it back down cleanly.

## Install

This repo is a self-contained nvim configuration. Install = clone the
source somewhere in your dev tree, then symlink that path into XDG
config (`$XDG_CONFIG_HOME/nvim`, default `~/.config/nvim`). nvim picks
it up natively from there.

No `install.sh` ships in this repo on purpose: orchestration (clone +
symlink + backup of pre-existing config + Brewfile) belongs in
[vovinacci/dotfiles](https://github.com/vovinacci/dotfiles). This doc
is the contract; dotfiles' bootstrap script implements it.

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

After first launch, run `:BootstrapTools` (or `make bootstrap`) once
to install every mason package, LSP server, and metals jars.

### Coexisting with another nvim config (NVIM_APPNAME)

To run this config side-by-side with another (LazyVim, kickstart,
etc.) without disturbing `~/.config/nvim`:

```sh
ln -s "$WORKSPACE/nvim-config" ~/.config/nvim-vovinacci
alias nv='NVIM_APPNAME=nvim-vovinacci nvim'
```

`nv` runs this config from `~/.config/nvim-vovinacci`; bare `nvim`
keeps using whatever lives at `~/.config/nvim`. Data and cache dirs
split the same way (`~/.local/share/nvim-vovinacci`,
`~/.cache/nvim-vovinacci`), so plugin state never collides.

## System dependencies

| Tool                 | Used by                                            |
|----------------------|----------------------------------------------------|
| `tree-sitter`        | nvim-treesitter parser builds                      |
| `fzf`                | fzf-lua                                            |
| `ripgrep`            | fzf-lua live grep                                  |
| `fd`                 | fzf-lua file scan, projects                        |
| `go`                 | mason builds gopls / gofumpt / goimports / delve via `go install` |
| JDK 11+              | nvim-metals (Scala LSP runtime)                    |
| `coursier`           | nvim-metals' :MetalsInstall                        |
| `yamllint`           | nvim-lint (Python tool, needs Python >= 3.10)      |
| `rustup`             | rustaceanvim + rustfmt (conform)                   |
| `lazygit`            | git tool window (`<leader>gg`)                     |
| `terraform` / `tofu` | terraform_fmt (conform), optional                  |

macOS: `brew install tree-sitter-cli fzf ripgrep fd go openjdk@21 coursier yamllint rustup lazygit`

System packages are tracked in
[vovinacci/dotfiles](https://github.com/vovinacci/dotfiles). The
table above is the requirements view.

Terraform CLI is HashiCorp BSL since 2023. Choose `brew install
hashicorp/tap/terraform` (BSL) or `brew install opentofu` (MPL-2.0
fork). Either provides the `fmt` subcommand conform invokes.

Mason vs system installation policy: see
[DESIGN.md "Tool installation policy"](DESIGN.md#tool-installation-policy).

## Bootstrap and update

Two user commands cover the install lifecycle; see
[DESIGN.md "Bootstrap / update workflow"](DESIGN.md#bootstrap--update-workflow)
for design rationale.

| When                                              | Command                  |
|---------------------------------------------------|--------------------------|
| First clone / after editing MASON_TOOLS or SERVERS | `:BootstrapTools` or `make bootstrap` |
| Routine refresh                                   | `:UpdateAll` or `make update` |
| Bump a quarantined plugin                         | `:Lazy update <name>`    |
| Bump system binaries                              | `brew upgrade <name>`    |

Quarantined plugins: `nvim-metals`, `rustaceanvim`, `blink.cmp`,
`mason.nvim`, `mason-lspconfig.nvim`. `:UpdateAll` skips them; bump
one per commit so regressions bisect.

Lockfiles (commit alongside source):

- `lazy-lock.json` — plugin pins (lazy.nvim writes)
- `mason-lock.json` — mason package pins (mason-lock.nvim writes)

## Per-machine config

`lua/config/local.lua` is gitignored. Copy from
`lua/config/local.lua.example` and set machine-specific values
(currently `vim.g.project_roots` for `<leader>fp`).

## Uninstall / cleanup

Tearing down is the install steps in reverse. Most users only need
the first two; the rest matter when you actually want to reclaim
disk or wipe state.

```sh
WORKSPACE="${WORKSPACE:-$HOME/src/vovinacci}"
APPNAME="${NVIM_APPNAME:-nvim}"
TARGET="${XDG_CONFIG_HOME:-$HOME/.config}/$APPNAME"

# 1. Remove the symlink (or move aside the dir).
unlink "$TARGET" 2>/dev/null || rm -rf "$TARGET"

# 2. Restore the most recent backup if you had pre-existing config.
ls -1dt "$TARGET".bak.* 2>/dev/null | head -n 1 | xargs -I{} mv {} "$TARGET"

# 3. Remove the source repo (only if you do not want to keep the code).
rm -rf "$WORKSPACE/nvim-config"

# 4. Remove plugin / mason / session data for THIS config only.
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/$APPNAME"
rm -rf "${XDG_STATE_HOME:-$HOME/.local/state}/$APPNAME"
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/$APPNAME"
```

Notes:

- Steps 1-2 are the safe minimum. Steps 3-4 are destructive
  (plugins re-download on next launch; sessions are gone).
- When using NVIM_APPNAME, all paths above use `$APPNAME` so you
  only wipe one config's state. Default appname is `nvim`.
- System packages (brew installs from sysdeps table) are NOT
  removed by this — they belong to dotfiles, uninstall via brew if
  no longer wanted.
- Metals jars cached by coursier live in
  `~/Library/Caches/Coursier/` on macOS. Safe to delete but
  re-downloads next `:MetalsInstall`; also used by any other
  coursier-based tool you have.

## Troubleshooting

### macOS Terminal.app + `<C-h>`

Apple's Terminal.app delivers `<C-h>` as backspace, breaking the
smart-splits window-nav chord. Use a terminal that distinguishes
`<C-h>` from `<BS>`: iTerm2, WezTerm, Kitty, Alacritty, Ghostty.

Or configure your terminal to send `^[[104;5u` for `Ctrl-h` (CSI-u
protocol) and enable CSI-u handling in Neovim.

### Metals first-run banner

If a fresh clone shows `[nvim-metals] You can do this using
:MetalsInstall`, run that command once interactively from a `.scala`
buffer. `make bootstrap` already handles this automatically via a
headless temp-file primer, but the interactive path stays available
as a fallback.

Metals downloads its jars via coursier into
`~/Library/Caches/Coursier/`. After first install, the banner stops
recurring.

### `:DebugInfo`

Dumps Neovim version, runtime paths, lazy plugin inventory,
treesitter parser status, clipboard provider, terminal env. First
port of call when something looks off.

### `make health`

Wraps `:checkhealth` for the whole config. Exits non-zero on ERROR
lines, surfaces WARN lines. Useful before reporting an issue.
