-- Headless LSP attach test.
--
-- Run from repo root via Makefile, NOT with -u NONE: full init is needed
-- so lazy.nvim loads mason-lspconfig and the LSP servers can attach.
--
-- For each (fixture, expected_client_name) pair: open the fixture, wait
-- up to ATTACH_TIMEOUT_MS for an LSP client matching the expected name.
-- If the corresponding mason package is not installed, the test is
-- skipped (SKIP) rather than failing -- run `make bootstrap` and retry.
local ATTACH_TIMEOUT_MS = 15000

local CASES = {
  { path = "test/fixtures/lua/sample.lua", client = "lua_ls" },
  { path = "test/fixtures/go/main.go", client = "gopls" },
  { path = "test/fixtures/json/sample.json", client = "jsonls" },
  { path = "test/fixtures/yaml/sample.yaml", client = "yamlls" },
  { path = "test/fixtures/terraform/sample.tf", client = "terraformls" },
  { path = "test/fixtures/dockerfile/Dockerfile", client = "dockerls" },
  { path = "test/fixtures/bash/sample.sh", client = "bashls" },
}

-- Force-load mason + mason-lspconfig so the registry and the
-- lspconfig->mason name translation are queryable. Both are lazy-loaded
-- on BufReadPre normally; we have not opened any file yet.
local ok_lazy, lazy = pcall(require, "lazy")
if ok_lazy then lazy.load({ plugins = { "mason.nvim", "mason-lspconfig.nvim" } }) end

local function package_installed(client_name)
  local ok_mlsp, mlsp = pcall(require, "mason-lspconfig")
  if not ok_mlsp then return false end
  local mapping = mlsp.get_mappings().lspconfig_to_package[client_name]
  if not mapping then return false end
  local ok_reg, registry = pcall(require, "mason-registry")
  if not ok_reg then return false end
  local ok_pkg, pkg = pcall(registry.get_package, mapping)
  if not ok_pkg then return false end
  return pkg:is_installed()
end

local function wait_for_client(name, bufnr, timeout_ms)
  local deadline = vim.uv.now() + timeout_ms
  while vim.uv.now() < deadline do
    for _, c in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
      if c.name == name then return true end
    end
    vim.wait(200)
  end
  return false
end

local failed, skipped = 0, 0
for _, c in ipairs(CASES) do
  if not package_installed(c.client) then
    io.write(string.format("SKIP %-42s -> %s (mason package not installed)\n", c.path, c.client))
    skipped = skipped + 1
  else
    vim.cmd("edit " .. vim.fn.fnameescape(c.path))
    local bufnr = vim.api.nvim_get_current_buf()
    if wait_for_client(c.client, bufnr, ATTACH_TIMEOUT_MS) then
      io.write(string.format("ok   %-42s -> %s\n", c.path, c.client))
    else
      io.stderr:write(string.format("FAIL %-42s -> %s never attached\n", c.path, c.client))
      failed = failed + 1
    end
  end
end

io.write(string.format("\nresults: %d ok, %d skipped, %d failed\n", #CASES - failed - skipped, skipped, failed))

if failed > 0 then vim.cmd("cq " .. failed) end
