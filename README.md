# nvim-config

Personal Neovim configuration built on
[lazy.nvim](https://github.com/folke/lazy.nvim). IDE-refugee defaults
(JetBrains / VSCode parity where it does not cost meaningful editor
quality), aggressive lazy-loading, opinionated keymaps, OSC52
clipboard for SSH, no surprises.

## Documentation

| Doc | For |
|---|---|
| [docs/INSTALL.md](docs/INSTALL.md) | Install, bootstrap, update, uninstall, system deps, troubleshooting |
| [docs/KEYBINDINGS.md](docs/KEYBINDINGS.md) | Full keymap reference |
| [docs/DESIGN.md](docs/DESIGN.md) | Architecture, lazy-loading discipline, tool installation policy, LSP setup, big-file invariants, terminal UX, ... |
| [CONTRIBUTING.md](CONTRIBUTING.md) | PR workflow, commit conventions, style, how to add a plugin / mason tool / LSP / fixture |
| [AGENTS.md](AGENTS.md) | AI tool rules (delta over human docs) |

## Quick start

```sh
WORKSPACE="${WORKSPACE:-$HOME/src/vovinacci}"
git clone https://github.com/vovinacci/nvim-config.git "$WORKSPACE/nvim-config"
ln -s "$WORKSPACE/nvim-config" ~/.config/nvim
nvim                            # lazy.nvim bootstraps and installs all pinned plugins
:BootstrapTools                 # or `make bootstrap` -- install mason packages + LSP servers + metals jars
```

Pre-existing `~/.config/nvim`? Back it up first — see
[INSTALL.md "Manual install"](docs/INSTALL.md#manual-install).

System dependencies (tree-sitter, fzf, ripgrep, fd, JDK, coursier,
yamllint, rustup, lazygit, ...) live with
[vovinacci/dotfiles](https://github.com/vovinacci/dotfiles); full
table in
[INSTALL.md "System dependencies"](docs/INSTALL.md#system-dependencies).

## Daily-driver keymaps

`<space>` is leader. which-key shows the menu after the prefix.

| Key | Action |
|---|---|
| `<leader><space>` | Files picker |
| `<leader>,` | Buffers picker |
| `<leader>/` | Live grep |
| `<leader>e` | Toggle file tree |
| `<leader>gg` | lazygit (float) |
| `<C-\>` | Toggle terminal (bottom) |
| `<leader>xx` | Workspace diagnostics drawer |
| `<S-h>` / `<S-l>` | Prev / next buffer |

Full reference: [docs/KEYBINDINGS.md](docs/KEYBINDINGS.md).

## Tests

```sh
make test    # smoke + ft + lsp + lint-test + format-test + session + check-lockfile + lint
make help    # enumerate every target
```

Design rationale per target:
[docs/DESIGN.md "Testing strategy"](docs/DESIGN.md#testing-strategy).

## License

MIT. See [LICENSE](LICENSE).
