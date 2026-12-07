-- mason-lock.json: the mason packages this config declares and the version
-- each one runs at. Two rules (docs/DESIGN.md "Bootstrap / update workflow"):
--
-- * The lockfile holds exactly the declared set: MASON_TOOLS plus the mason
--   packages behind SERVERS (lua/config/packages.lua). check() enforces it.
-- * Only update() writes the lockfile. restore() installs from it and never
--   writes, so starting nvim or running `make bootstrap` cannot bump a pin.
--
-- Replaces mason-lock.nvim (it wrote every installed package on every install
-- event) and mason-tool-installer.nvim (it installed latest on startup).
local M = {}

local function lockfile_path() return vim.fn.stdpath("config") .. "/mason-lock.json" end

-- mason and mason-lspconfig load on BufReadPre; commands and make targets run
-- before any buffer exists.
local function registry()
  local ok, lazy = pcall(require, "lazy")
  if ok then lazy.load({ plugins = { "mason.nvim", "mason-lspconfig.nvim" } }) end
  return require("mason-registry")
end

---Sorted mason package names the config declares.
---@return string[] names
---@return string[] unmapped LSP servers mason-lspconfig has no package for
function M.declared()
  registry()
  local packages = require("config.packages")
  local to_package = require("mason-lspconfig.mappings").get_mason_map().lspconfig_to_package
  local names, unmapped = vim.list_extend({}, packages.tools), {}
  for server in pairs(packages.servers) do
    if to_package[server] then
      table.insert(names, to_package[server])
    else
      table.insert(unmapped, server)
    end
  end
  table.sort(names)
  table.sort(unmapped)
  return names, unmapped
end

---@return table<string, string> versions package name -> locked version
function M.read()
  local fd = io.open(lockfile_path(), "r")
  if not fd then return {} end
  local data = fd:read("*a")
  fd:close()
  return vim.json.decode(data)
end

---@param versions table<string, string>
local function write(versions)
  local names = vim.tbl_keys(versions)
  table.sort(names)
  local lines = {}
  for _, name in ipairs(names) do
    table.insert(lines, ("  %s: %s"):format(vim.json.encode(name), vim.json.encode(versions[name])))
  end
  local fd = assert(io.open(lockfile_path(), "w"))
  fd:write("{\n" .. table.concat(lines, ",\n") .. "\n}\n")
  fd:close()
end

---Whether restore() has to (re)install `pkg` to reach `locked`.
---@param pkg Package
---@param locked string version from mason-lock.json
---@param strict boolean true for `make bootstrap`, false for the startup restore
---@return boolean
local function needs_install(pkg, locked, strict)
  if not pkg:is_installed() then return true end
  -- The startup restore leaves a hand-installed version alone so trying one
  -- out is possible; bootstrap and CI still enforce the lock.
  return strict and pkg:get_installed_version() ~= locked
end

-- Calls fn once `pkg` is not installing. Another operation (the startup
-- restore, a :MasonInstall) may still be installing it; this one runs after.
local function when_idle(pkg, fn)
  if not pkg:is_installing() then return fn() end
  vim.defer_fn(function() when_idle(pkg, fn) end, 200)
end

---Installs `targets` (name -> version, or false for latest) and calls
---on_done(failures, failed) once every install has finished. `still_needed`,
---when given, is asked again after an install already running for the package
---has finished, so a user's own :MasonInstall is not replaced by the pin.
---@param targets table<string, string|false>
---@param on_done fun(failures: string[], failed: table<string, true>)
---@param still_needed? fun(pkg: table, version: string|false): boolean
local function install(targets, on_done, still_needed)
  local reg = registry()
  local pending, failures, failed = 0, {}, {}
  local function settle()
    if pending == 0 then on_done(failures, failed) end
  end
  for name, version in pairs(targets) do
    local ok, pkg = pcall(reg.get_package, name)
    if not ok then
      table.insert(failures, name .. ": not in the mason registry")
      failed[name] = true
    else
      pending = pending + 1
      when_idle(pkg, function()
        if still_needed and not still_needed(pkg, version) then
          pending = pending - 1
          return settle()
        end
        pkg:install(
          { version = version or nil },
          vim.schedule_wrap(function(success, err)
            if not success then
              table.insert(failures, name .. ": " .. tostring(err))
              failed[name] = true
            end
            pending = pending - 1
            settle()
          end)
        )
      end)
    end
  end
  settle()
end

---Runs `step(done)` after a registry refresh; blocks until done() when
---opts.wait is set, so headless nvim does not exit mid-download.
---@return boolean finished false when opts.wait timed out
local function run(opts, step)
  local finished = false
  registry().refresh(function()
    step(function() finished = true end)
  end)
  if not opts.wait then return true end
  vim.wait(30 * 60 * 1000, function() return finished end, 200)
  if not finished then vim.notify("mason-lock: timed out after 30 minutes", vim.log.levels.ERROR) end
  return finished
end

local function report(what, failures)
  if #failures == 0 then return true end
  vim.notify(what .. " failed:\n  " .. table.concat(failures, "\n  "), vim.log.levels.ERROR)
  return false
end

---Installs every locked package that needs_install() selects. Never writes.
---@param opts? { wait?: boolean, strict?: boolean }
function M.restore(opts)
  opts = opts or {}
  local lock = M.read()
  local ok = true
  local finished = run(opts, function(done)
    local reg = registry()
    local targets = {}
    for name, version in pairs(lock) do
      local found, pkg = pcall(reg.get_package, name)
      if not found or needs_install(pkg, version, opts.strict == true) then targets[name] = version end
    end
    if vim.tbl_isempty(targets) then return done() end
    vim.notify("mason-lock: installing " .. table.concat(vim.tbl_keys(targets), ", "), vim.log.levels.INFO)
    install(targets, function(failures)
      ok = report("mason-lock restore", failures)
      done()
    end, function(pkg, version) return needs_install(pkg, version, opts.strict == true) end)
  end)
  return ok and finished
end

---Installs the latest version of every declared package, then writes the
---lockfile from what is installed. A failed package keeps its old pin.
---@param opts? { wait?: boolean }
function M.update(opts)
  opts = opts or {}
  local ok = true
  local finished = run(opts, function(done)
    local names = M.declared()
    local targets = {}
    for _, name in ipairs(names) do
      targets[name] = false
    end
    install(targets, function(failures, failed)
      ok = report("mason-lock update", failures)
      local reg, versions, old = registry(), {}, M.read()
      for _, name in ipairs(names) do
        if failed[name] then
          versions[name] = old[name]
        else
          versions[name] = reg.get_package(name):get_installed_version()
        end
      end
      write(versions)
      done()
    end)
  end)
  return ok and finished
end

---Compares the lockfile with the declared set.
---@return string[] problems empty when they match
function M.check()
  local names, unmapped = M.declared()
  local lock, problems = M.read(), {}
  local declared = {}
  for _, name in ipairs(names) do
    declared[name] = true
    if not lock[name] then table.insert(problems, "not locked: " .. name) end
  end
  for name in pairs(lock) do
    if not declared[name] then table.insert(problems, "locked but not declared: " .. name) end
  end
  for _, server in ipairs(unmapped) do
    table.insert(problems, "no mason package for LSP server: " .. server)
  end
  table.sort(problems)
  return problems
end

return M
