-- User commands for bootstrap / update workflows.
--
-- Strategy (see README "How to update"):
--   :BootstrapTools  -- install everything (mason tools + LSP servers).
--                       Run after fresh clone or after editing MASON_TOOLS /
--                       SERVERS in lua/plugins/lsp.lua.
--   :UpdateAll       -- routine refresh: bulk :Lazy update (minus
--                       quarantine) + :MasonToolsUpdate.
--   :Lazy update <p> -- quarantined plugins bumped one-per-commit so
--                       regressions bisect cleanly.

-- AGENTS.md quarantine list: do not bulk-bump.
local QUARANTINE = {
  "nvim-metals",
  "rustaceanvim",
  "blink.cmp",
  "mason.nvim",
  "mason-lspconfig.nvim",
}

-- Mason ecosystem plugins are lazy-loaded on BufReadPre/BufNewFile, so the
-- :Mason*/MasonTools* commands are not registered until the user opens a
-- file. Force-load them before invoking so :BootstrapTools / :UpdateAll
-- work from a cold start with no buffers.
local MASON_PLUGINS = {
  "mason.nvim",
  "mason-lspconfig.nvim",
  "mason-tool-installer.nvim",
  "mason-lock.nvim",
}

local function ensure_mason_loaded()
  local ok, lazy = pcall(require, "lazy")
  if ok then lazy.load({ plugins = MASON_PLUGINS }) end
end

local function has_coursier()
  return vim.fn.executable("cs") == 1 or vim.fn.executable("coursier") == 1
end

local function install_metals_jars()
  -- nvim-metals is lazy-loaded on ft=scala/sbt/java. Force-load so
  -- :MetalsInstall is registered, then invoke it. The command itself
  -- handles the coursier shell-out and writes metals jars into the
  -- coursier cache (~/Library/Caches/Coursier/...).
  local ok_lazy, lazy = pcall(require, "lazy")
  if ok_lazy then lazy.load({ plugins = { "nvim-metals" } }) end
  pcall(vim.cmd, "MetalsInstall")
end

vim.api.nvim_create_user_command("BootstrapTools", function()
  -- Loading mason-lspconfig triggers its ensure_installed (lspconfig
  -- names from SERVERS in lua/plugins/lsp.lua, translated to mason pkg
  -- names internally). Loading mason-tool-installer triggers MASON_TOOLS
  -- install. Explicit :MasonToolsInstall is redundant once loaded but
  -- harmless and useful as a re-trigger after editing MASON_TOOLS.
  ensure_mason_loaded()
  vim.cmd("MasonToolsInstall")

  local metals_msg
  if has_coursier() then
    install_metals_jars()
    metals_msg = " + metals jars"
  else
    metals_msg = " (metals jars skipped: brew install coursier first)"
  end

  vim.notify(
    "BootstrapTools: queued mason tools + LSP servers" .. metals_msg ..
      ". Watch :Mason for progress.",
    vim.log.levels.INFO
  )
end, { desc = "Install mason tools + LSP servers + metals jars" })

vim.api.nvim_create_user_command("UpdateAll", function()
  ensure_mason_loaded()
  local ok_lazy, lazy = pcall(require, "lazy")
  if not ok_lazy then
    vim.notify("UpdateAll: lazy.nvim not loaded", vim.log.levels.ERROR)
    return
  end
  local quarantined = {}
  for _, name in ipairs(QUARANTINE) do
    quarantined[name] = true
  end
  local plugins = {}
  for _, p in pairs(lazy.plugins()) do
    if not quarantined[p.name] then
      table.insert(plugins, p.name)
    end
  end
  vim.cmd("MasonToolsUpdate")
  lazy.update({ plugins = plugins, show = true, wait = false })
  vim.notify(
    "UpdateAll: bulk-updating " .. #plugins .. " plugins + mason tools. " ..
      "Quarantined (bump per-commit): " .. table.concat(QUARANTINE, ", "),
    vim.log.levels.INFO
  )
end, { desc = "Update plugins (ex-quarantine) + mason tools" })
