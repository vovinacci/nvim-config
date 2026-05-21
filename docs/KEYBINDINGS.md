# Keybindings

`<space>` is leader. `<leader>` then wait — which-key shows the
namespace menu.

## Top-level chords

| Key | Action |
|---|---|
| `<C-s>` | Save buffer |
| `<C-\>` | Toggle terminal (bottom dock) |
| `<C-h/j/k/l>` | Move between splits + tmux panes (smart-splits, works in t mode too) |
| `<A-h/j/k/l>` | Resize current split |
| `<S-h>` / `<S-l>` | Prev / next buffer |
| `<C-d>` / `<C-u>` | Half-page down / up (auto-centered) |
| `s` | flash.nvim jump |
| `gz`-prefix | mini.surround (add / change / delete) |
| `]h` / `[h` | Next / prev git hunk |
| `gd` / `gD` / `gr` / `gi` | LSP: definition / declaration / references / impl |
| `K` | LSP: hover |

## `<leader>` aliases (daily-driver shortcuts)

| Key | Action |
|---|---|
| `<leader><space>` | Files picker |
| `<leader>,` | Buffers picker |
| `<leader>/` | Live grep |
| `<leader>e` | Toggle neo-tree |
| `<leader>o` | Toggle outline |
| `<leader>1` .. `<leader>9` | Jump to buffer N by position |

## Buffers (`<leader>b*`)

| Key | Action |
|---|---|
| `bd` | Delete buffer (keeps split) |
| `bo` | Close other buffers |
| `bl` / `br` / `bD` | Close to left / right / all |
| `bp` / `bP` / `bX` | Pin / pick (letter) / pick-close |
| `bn` | New buffer (`:enew`) |

## Find (`<leader>f*`, fzf-lua)

| Key | Action |
|---|---|
| `ff` | Files |
| `fg` | Live grep |
| `fb` | Buffers |
| `fr` | Recent files |
| `fw` | Grep word at cursor |
| `fd` | Diagnostics (workspace) |
| `fp` | Project picker |
| `fs` | Document symbols |
| `fS` | Workspace symbols |

## LSP (`<leader>l*`)

| Key | Action |
|---|---|
| `la` | Code action |
| `lR` | Rename |
| `lf` | Format buffer / range (conform) |
| `lh` | Toggle inlay hints |

Definition (`gd`) and references (`gr`) use vim-standard bare chords.

## Terminal (`<leader>t*`)

| Key | Action |
|---|---|
| `tt` | Toggle terminal |
| `tb` / `tf` / `tv` | Bottom / float / vertical |
| `ts` | sbt shell (persistent REPL) |

`<C-\>` toggles the default direction without leader.

## Git (`<leader>g*`)

| Key | Action |
|---|---|
| `gg` | lazygit (float) |
| `gf` | lazygit filtered to current file |
| `gs` / `gr` | Stage / reset hunk |
| `gS` / `gu` | Stage buffer / undo stage hunk |
| `gp` | Preview hunk |
| `gb` / `gB` | Blame line / toggle blame |
| `gd` / `gD` | Diff this / diff this against parent |

## Diagnostics + Trouble (`<leader>x*`)

| Key | Action |
|---|---|
| `xx` | Workspace diagnostics drawer |
| `xd` | Current-buffer diagnostics |
| `xs` | Document symbols pane |
| `xr` | LSP refs / defs / impls pane |
| `xq` / `xl` | Quickfix / loclist |

## Replace (`<leader>r*`, grug-far)

| Key | Action |
|---|---|
| `rr` | Open replacer (empty) |
| `rw` | Open prefilled with word under cursor |
| `rb` | Scoped to current buffer only |
| visual `r` | Use selection as search pattern |

## Test (`<leader>T*`, neotest)

| Key | Action |
|---|---|
| `Tt` | Run nearest |
| `TT` | Run file |
| `Ta` | Run project |
| `Td` | Debug nearest (DAP strategy) |
| `Tr` / `Tx` | Run last / stop |
| `Ts` | Toggle summary side panel |
| `To` / `TO` | Open output / toggle output panel |

## Debug (`<leader>d*`, nvim-dap)

| Key | Action |
|---|---|
| `db` / `dB` | Toggle / conditional breakpoint |
| `dc` / `dt` | Continue / terminate |
| `di` / `do` / `dO` | Step into / over / out |
| `dr` / `dl` | Open REPL / run last |
| `du` | Toggle dap-ui |

## Session (`<leader>q*`, persistence)

| Key | Action |
|---|---|
| `qs` | Load cwd session |
| `ql` | Load last session |
| `qS` | Pick from session list |
| `qd` | Stop auto-saving for this session |

Bare `nvim` (no args) auto-restores last cwd session; `nvim
<file>` or `nvim .` skips restore.

## Window (`<leader>w*`)

| Key | Action |
|---|---|
| `ws` / `wv` | Horizontal / vertical split |
| `wc` | Close window |
