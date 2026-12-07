-- User commands for bootstrap / update workflows. The whole lifecycle is in
-- docs/DESIGN.md "Bootstrap / update workflow":
--   :BootstrapTools  -- install everything at locked versions. Never writes
--                       a lockfile.
--   :UpdateAll       -- bulk :Lazy update (minus QUARANTINE) + every declared
--                       mason package to latest; rewrites both lockfiles.
--   :Lazy update <p> -- quarantined plugins, bumped one per commit so
--                       regressions bisect cleanly.

-- Single source of the quarantine list; the docs link here instead of
-- repeating it.
local QUARANTINE = {
  "nvim-metals",
  "rustaceanvim",
  "blink.cmp",
  "mason.nvim",
  "mason-lspconfig.nvim",
}

local mason_lock = require("config.mason_lock")

local function has_coursier() return vim.fn.executable("cs") == 1 or vim.fn.executable("coursier") == 1 end

local function is_headless() return #vim.api.nvim_list_uis() == 0 end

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

-- Headless runs exit non-zero on failure so make and CI see it.
local function fail_headless(ok)
  if not ok and is_headless() then vim.cmd("cquit 1") end
end

-- Runs :Lazy update for `plugins`. Headless, it waits and reports failed
-- tasks: lazy logs them on the plugin and still exits 0.
---@return boolean ok
local function lazy_update(lazy, plugins)
  lazy.update({ plugins = plugins, show = not is_headless(), wait = is_headless() })
  if not is_headless() then return true end
  local errors = {}
  for _, p in pairs(lazy.plugins()) do
    for _, task in ipairs(p._.tasks or {}) do
      if task:has_errors() then table.insert(errors, p.name .. ": " .. task.name) end
    end
  end
  if #errors > 0 then vim.notify("Lazy update failed:\n  " .. table.concat(errors, "\n  "), vim.log.levels.ERROR) end
  return #errors == 0
end

vim.api.nvim_create_user_command("BootstrapTools", function()
  -- Strict restore: every package ends at exactly its locked version.
  local ok = mason_lock.restore({ wait = is_headless(), strict = true })

  local metals_msg
  if has_coursier() then
    install_metals_jars()
    metals_msg = " + metals jars"
  else
    metals_msg = " (metals jars skipped: coursier not on PATH)"
  end

  vim.notify("BootstrapTools: mason packages restored from lockfile" .. metals_msg .. ".", vim.log.levels.INFO)
  fail_headless(ok)
end, { desc = "Install mason packages + metals jars at locked versions" })

vim.api.nvim_create_user_command("UpdateAll", function()
  local ok_lazy, lazy = pcall(require, "lazy")
  if not ok_lazy then
    vim.notify("UpdateAll: lazy.nvim not loaded", vim.log.levels.ERROR)
    return fail_headless(false)
  end
  local quarantined = {}
  for _, name in ipairs(QUARANTINE) do
    quarantined[name] = true
  end
  local plugins = {}
  for _, p in pairs(lazy.plugins()) do
    if not quarantined[p.name] then table.insert(plugins, p.name) end
  end
  vim.notify(
    "UpdateAll: updating " .. #plugins .. " plugins + mason packages. Quarantined: " .. table.concat(QUARANTINE, ", "),
    vim.log.levels.INFO
  )
  local lazy_ok = lazy_update(lazy, plugins)
  fail_headless(mason_lock.update({ wait = is_headless() }) and lazy_ok)
end, { desc = "Update plugins (ex-quarantine) + mason packages; rewrites both lockfiles" })

vim.api.nvim_create_user_command("LazyUpdateOne", function(args)
  local ok_lazy, lazy = pcall(require, "lazy")
  fail_headless(ok_lazy and lazy_update(lazy, { args.args }))
end, { nargs = 1, desc = "Update one plugin; headless exits non-zero when it fails" })

vim.api.nvim_create_user_command(
  "MasonLockRestore",
  function() fail_headless(mason_lock.restore({ wait = is_headless(), strict = true })) end,
  { desc = "Install every mason package at its locked version" }
)

vim.api.nvim_create_user_command(
  "MasonLockUpdate",
  function() fail_headless(mason_lock.update({ wait = is_headless() })) end,
  { desc = "Update every declared mason package to latest; rewrites mason-lock.json" }
)

vim.api.nvim_create_user_command("MasonLockCheck", function()
  local problems = mason_lock.check()
  if #problems == 0 then
    if not is_headless() then vim.notify("mason-lock.json matches the declared packages", vim.log.levels.INFO) end
  else
    vim.notify("mason-lock.json:\n  " .. table.concat(problems, "\n  "), vim.log.levels.ERROR)
  end
  fail_headless(#problems == 0)
end, { desc = "Check mason-lock.json against the declared packages" })
