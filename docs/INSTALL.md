# Install, bootstrap, update, uninstall

Operational guide for getting this config onto a machine, keeping it
fresh, and tearing it back down cleanly.

## Install

This repo is a self-contained nvim configuration. Install = clone the
source somewhere in your dev tree, then symlink that path into XDG
config (`$XDG_CONFIG_HOME/nvim`, default `~/.config/nvim`). nvim picks
it up natively from there.

No `install.sh` ships in this repo on purpose: orchestration belongs in
[vovinacci/dotfiles](https://github.com/vovinacci/dotfiles). Its
`chezmoi apply` clones this repo into `~/.config/nvim`, keeps it on
`main` and runs `make bootstrap` when it moves. This doc is the
contract; dotfiles implements it.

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

Opening the first file (or running a Mason command) installs missing
mason packages at their locked versions in the background. `make bootstrap` does the same synchronously, also
forces every package and plugin to its pin, removes plugins no longer in the
spec, and fetches metals jars.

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

On the NixOS hosts
[vovinacci/nixos-config](https://github.com/vovinacci/nixos-config)
installs them. The table above is the requirements view.

Terraform CLI is HashiCorp BSL since 2023. Formatting needs the
`terraform` binary: conform's `terraform_fmt` runs `terraform fmt` and has
no `tofu` fallback, so an `opentofu`-only setup does not format.

Mason vs system installation policy: see
[DESIGN.md "Tool installation policy"](DESIGN.md#tool-installation-policy).

## Bootstrap and update

See [DESIGN.md "Bootstrap / update workflow"](DESIGN.md#bootstrap--update-workflow)
for the design; lockfiles change only through an update.

| When | Command |
|---|---|
| Fresh clone, or a lockfile changed upstream | `make bootstrap` |
| Routine refresh | `make update`, then commit the lockfile diff |
| Bump a quarantined plugin | `make update-one P=<name>`, one per commit |
| Bump system binaries | the system package manager |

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
- System packages (the sysdeps table) are NOT removed by this —
  they belong to nixos-config.
- Metals jars cached by coursier live in
  `~/.cache/coursier/`. Safe to delete but
  re-downloads next `:MetalsInstall`; also used by any other
  coursier-based tool you have.

## Troubleshooting

### Metals first-run banner

If a fresh clone shows `[nvim-metals] You can do this using
:MetalsInstall`, run that command once interactively from a `.scala`
buffer. `make bootstrap` already handles this automatically via a
headless temp-file primer, but the interactive path stays available
as a fallback.

Metals downloads its jars via coursier into
`~/.cache/coursier/`. After first install, the banner stops
recurring.

### `:DebugInfo`

Dumps Neovim version, runtime paths, lazy plugin inventory,
treesitter parser status, clipboard provider, terminal env. First
port of call when something looks off.

### `make health`

Wraps `:checkhealth` for the whole config. Exits non-zero on ERROR
lines, surfaces WARN lines. Useful before reporting an issue.
