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
--
-- LSP server names: keep in sync with SERVERS keys in
-- lua/plugins/lsp.lua. Small list, low drift risk.
local LSP_SERVERS = {
  "lua_ls",
  "gopls",
  "yamlls",
  "jsonls",
  "bashls",
  "terraformls",
  "dockerls",
  "taplo",
}

-- AGENTS.md quarantine list: do not bulk-bump.
local QUARANTINE = {
  "nvim-metals",
  "rustaceanvim",
  "blink.cmp",
  "mason.nvim",
  "mason-lspconfig.nvim",
}

vim.api.nvim_create_user_command("BootstrapTools", function()
  vim.cmd("MasonToolsInstall")
  vim.cmd("MasonInstall " .. table.concat(LSP_SERVERS, " "))
  vim.notify(
    "BootstrapTools: queued mason tools + " .. #LSP_SERVERS ..
      " LSP servers. Watch progress with :Mason.",
    vim.log.levels.INFO
  )
end, { desc = "Install every mason tool + LSP server" })

vim.api.nvim_create_user_command("UpdateAll", function()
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
