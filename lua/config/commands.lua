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

local function has_coursier() return vim.fn.executable("cs") == 1 or vim.fn.executable("coursier") == 1 end

local function is_headless() return #vim.api.nvim_list_uis() == 0 end

-- Block until no mason package is mid-install. Covers both
-- mason-tool-installer (MASON_TOOLS) and mason-lspconfig (SERVERS auto-
-- install on load) so `make bootstrap` does not let nvim exit while
-- background downloads are still running.
local function wait_for_mason_installs(timeout_ms)
  local ok, registry = pcall(require, "mason-registry")
  if not ok then return end
  vim.wait(timeout_ms or 300000, function()
    for _, pkg in pairs(registry.get_all_packages()) do
      if pkg:is_installing() then return false end
    end
    return true
  end, 500)
end

local function install_metals_jars()
  -- nvim-metals' install_or_update needs a primed config cache and a
  -- valid scala buffer; both require interactive use. Skip in headless
  -- and tell the user. For interactive sessions, :MetalsInstall (which
  -- this delegates to) is async -- user can watch the message area.
  if is_headless() then
    vim.notify(
      "BootstrapTools: metals jar install skipped (needs interactive nvim + scala buffer). "
        .. "Open any .scala file once, then run :MetalsInstall.",
      vim.log.levels.WARN
    )
    return
  end
  local ok_lazy, lazy = pcall(require, "lazy")
  if ok_lazy then lazy.load({ plugins = { "nvim-metals" } }) end
  pcall(vim.cmd, "MetalsInstall")
end

vim.api.nvim_create_user_command("BootstrapTools", function()
  -- Loading mason-lspconfig triggers its ensure_installed (lspconfig
  -- names from SERVERS in lua/plugins/lsp.lua, translated to mason pkg
  -- names internally). Loading mason-tool-installer triggers MASON_TOOLS
  -- install. In headless mode (make bootstrap) we must call the Sync
  -- variant AND wait for the mason-lspconfig pool so nvim does not exit
  -- mid-download.
  ensure_mason_loaded()
  if is_headless() then
    vim.cmd("MasonToolsInstallSync")
    wait_for_mason_installs()
  else
    vim.cmd("MasonToolsInstall")
  end

  local metals_msg
  if has_coursier() then
    install_metals_jars()
    metals_msg = is_headless() and " (metals: open scala buffer + :MetalsInstall interactively)" or " + metals jars"
  else
    metals_msg = " (metals jars skipped: brew install coursier first)"
  end

  vim.notify(
    "BootstrapTools: mason tools + LSP servers" .. metals_msg .. ". Watch :Mason for progress.",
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
    if not quarantined[p.name] then table.insert(plugins, p.name) end
  end
  if is_headless() then
    vim.cmd("MasonToolsUpdateSync")
    lazy.update({ plugins = plugins, show = false, wait = true })
    wait_for_mason_installs()
  else
    vim.cmd("MasonToolsUpdate")
    lazy.update({ plugins = plugins, show = true, wait = false })
  end
  vim.notify(
    "UpdateAll: bulk-updating "
      .. #plugins
      .. " plugins + mason tools. "
      .. "Quarantined (bump per-commit): "
      .. table.concat(QUARANTINE, ", "),
    vim.log.levels.INFO
  )
end, { desc = "Update plugins (ex-quarantine) + mason tools" })
