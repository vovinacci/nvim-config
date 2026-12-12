# Agent Rules - nvim-config

Inherits personal global rules (`~/.config/agents/personal.md`).
This file is the **agent-only delta** over the human documentation
— don't duplicate what's already documented; cross-reference it.

## Read first (canonical sources)

Agents MUST read and follow:

| Doc | Purpose |
|---|---|
| [README.md](README.md) | What this repo is, quick start, doc index |
| [CONTRIBUTING.md](CONTRIBUTING.md) | PR workflow, commit conventions, style, how to add plugin / mason tool / LSP / fixture |
| [docs/INSTALL.md](docs/INSTALL.md) | Install, bootstrap, update, uninstall, system deps, troubleshooting |
| [docs/KEYBINDINGS.md](docs/KEYBINDINGS.md) | Full keymap reference |
| [docs/DESIGN.md](docs/DESIGN.md) | Architecture, lazy-loading, tool installation policy, LSP setup, big-file invariants, terminal UX, AUX policy, testing strategy |

Everything humans need to use, modify, or contribute to this repo
lives in those files. **Do not duplicate any of it here.** Rules
below cover only agent behaviour that those docs don't (and
shouldn't) carry.

## Agent-only rules

### Tool-alias policy

AGENTS.md is the single source of truth for AI tool rules in this
repo. **Do not create per-tool aliases** (`CLAUDE.md`,
`.cursor/rules`, `.cursorrules`, `.windsurfrules`, `CONVENTIONS.md`,
…). Tools that don't honor `AGENTS.md` natively are out of scope.

### Docs are part of done

Done includes docs: the README or doc that describes the changed behaviour is
updated in the same change, or the summary says none was needed. Docs name the
file that holds a value rather than copying the value.

### Verify before recommending

Before adding or recommending a package / API / setting, **verify it
exists** in the actual registry / source / docs. Do not guess from
training data. Concrete probes:

- **Mason**: `nvim --headless -c 'lua local r=require("mason-registry"); r.refresh(function() print(r.has_package("<name>")) vim.cmd("qa!") end)'`
- **Treesitter**: `:lua print(require("nvim-treesitter.parsers").get_parser_configs()["<name>"] ~= nil)`
- **lspconfig ↔ mason name xlat**: `require("mason-lspconfig").get_mappings().lspconfig_to_package["<lspconfig_name>"]`
- **nixpkgs**: `nix eval --raw nixpkgs#<name>.version` (exit 0 if exists)
- **Plugin API**: read source under `~/.local/share/nvim/lazy/<plugin>/`

Single-shot rule: **zero broken-on-launch commits** caused by
unverified package or API names.

### Code-comment policy

- Comments document **why**, not what. Identifiers carry the what.
- No phase numbers, roadmap references, or punch-list IDs.
  Cross-link by `docs/DESIGN.md "<section name>"` (or other doc /
  section name) so renumbering never rots the cross-link.

### Lockfile discipline

Never bump `lazy-lock.json` or `mason-lock.json` as a side effect.
When `:Lazy install` of a new plugin re-resolves unrelated branch
tips, restore the lockfile and add only the single new entry by
hand. Same rule for mason-lock.

### When asked an open question

Investigate before suggesting. If a recommendation depends on the
current state of an external registry / file / API / lock, query
the live state — don't recall from prior knowledge.

## Rejected Findings

Patterns or suggestions previously evaluated and **rejected** for
this config. Format: `finding -- reason`. Future agents read this
before re-proposing them.

(none yet)
