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

local function load_nvim_metals()
  local ok_lazy, lazy = pcall(require, "lazy")
  if ok_lazy then lazy.load({ plugins = { "nvim-metals" } }) end
end

-- nvim-metals' install_or_update reads from a config cache that
-- only initialize_or_attach populates. initialize_or_attach in turn
-- requires a buffer backed by an on-disk file (it calls
-- vim.loop.fs_stat on the buffer name before doing anything else).
-- For headless `make bootstrap` we synthesise that prerequisite:
-- write a temp .scala file, open it, let our FileType autocmd run
-- through attach_when_ready (which calls initialize_or_attach once
-- coursier is on PATH), then call install_or_update(true) to block
-- until the metals jars finish downloading. Cleanup removes the
-- scratch file and wipes the buffer.
local function install_metals_jars_headless()
  if not has_coursier() then return false, "coursier missing" end
  load_nvim_metals()

  local tmpfile = vim.fn.tempname() .. ".scala"
  local fd = io.open(tmpfile, "w")
  if not fd then return false, "cannot create tempfile " .. tmpfile end
  fd:write("object Scratch\n")
  fd:close()

  local bufnr = vim.fn.bufadd(tmpfile)
  vim.fn.bufload(bufnr)
  vim.api.nvim_set_current_buf(bufnr)
  -- Force the FileType event in case the bufload above already ran
  -- past it without our autocmd registered.
  vim.bo[bufnr].filetype = "scala"

  -- Wait for our FileType autocmd to call initialize_or_attach,
  -- which sets the metals config cache.
  local ok_conf, conf = pcall(require, "metals.config")
  if not ok_conf then return false, "metals.config require failed" end
  local primed = vim.wait(10000, function() return conf.get_config_cache() ~= nil end, 200)
  if not primed then return false, "metals config cache never primed" end

  -- Sync install. install_or_update(true) blocks until the cs
  -- bootstrap process exits.
  local ok_install, install = pcall(require, "metals.install")
  if not ok_install then return false, "metals.install require failed" end
  install.install_or_update(true)

  -- Cleanup.
  pcall(vim.api.nvim_buf_delete, bufnr, { force = true })
  os.remove(tmpfile)
  return true
end

local function install_metals_jars()
  if not has_coursier() then return end
  if is_headless() then
    local ok, err = install_metals_jars_headless()
    if not ok then
      vim.notify(
        "BootstrapTools: metals jar install failed: "
          .. err
          .. ". "
          .. "Open any .scala file interactively and run :MetalsInstall.",
        vim.log.levels.WARN
      )
    end
    return
  end
  load_nvim_metals()
  pcall(vim.cmd, "MetalsInstall")
end

vim.api.nvim_create_user_command("BootstrapTools", function()
  ensure_mason_loaded()

  -- Reproducible install. mason-lock.json pins every mason package
  -- (MASON_TOOLS + the LSP servers in SERVERS + DAP adapters).
  -- :MasonLockRestore installs each at its locked version
  -- synchronously and suppresses mason-lock.nvim's auto-write while
  -- it runs, so a clone bootstrapped this way matches the committed
  -- lockfile exactly -- no drift, check-lockfile stays honest.
  pcall(vim.cmd, "MasonLockRestore")

  -- Catch MASON_TOOLS entries not yet in the lockfile (a package
  -- added to lua/plugins/lsp.lua since mason-lock.json was last
  -- written). These install at latest and SHOULD produce a
  -- mason-lock.json diff for the author to commit. On a complete
  -- lockfile this is a no-op.
  if is_headless() then
    vim.cmd("MasonToolsInstallSync")
    wait_for_mason_installs()
  else
    vim.cmd("MasonToolsInstall")
  end

  local metals_msg
  if has_coursier() then
    install_metals_jars()
    metals_msg = " + metals jars"
  else
    metals_msg = " (metals jars skipped: brew install coursier first)"
  end

  vim.notify("BootstrapTools: mason packages restored from lockfile" .. metals_msg .. ".", vim.log.levels.INFO)
end, { desc = "Install mason tools + LSP servers + metals jars (locked versions)" })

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
