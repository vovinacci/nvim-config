-- Headless linter test.
--
-- For each (fixture, expected_linter): open the fixture, set the
-- filetype, run nvim-lint, and assert at least one diagnostic with
-- source matching the expected linter surfaces within 10s. SKIP
-- when the linter binary is missing (mason not yet installed for
-- shellcheck/hadolint, system not yet installed for yamllint).
--
-- Verifies the end-to-end path: nvim-lint resolution -> spawn
-- linter binary -> parse output -> push to vim.diagnostic.
local CASES = {
  { path = "test/fixtures/bad/bad.yaml", ft = "yaml", linter = "yamllint" },
  { path = "test/fixtures/bad/bad.sh", ft = "bash", linter = "shellcheck" },
  { path = "test/fixtures/bad/Dockerfile", ft = "dockerfile", linter = "hadolint" },
}

-- Force-load mason so its bin dir is prepended to PATH (mason-installed
-- shellcheck / hadolint live there). nvim-lint must also be loaded
-- before try_lint is callable.
local ok_lazy, lazy = pcall(require, "lazy")
if ok_lazy then lazy.load({ plugins = { "mason.nvim", "nvim-lint" } }) end

local function binary_present(bin) return vim.fn.executable(bin) == 1 end

local function has_diagnostic_from(bufnr, source)
  for _, d in ipairs(vim.diagnostic.get(bufnr)) do
    if d.source == source then return true end
  end
  return false
end

local failed, skipped = 0, 0
for _, c in ipairs(CASES) do
  if not binary_present(c.linter) then
    io.write(string.format("SKIP %-42s -> %s (binary missing)\n", c.path, c.linter))
    skipped = skipped + 1
  else
    vim.cmd("edit " .. vim.fn.fnameescape(c.path))
    vim.bo.filetype = c.ft
    require("lint").try_lint(c.linter)
    local bufnr = vim.api.nvim_get_current_buf()
    local got = vim.wait(10000, function() return has_diagnostic_from(bufnr, c.linter) end, 200)
    if got then
      io.write(string.format("ok   %-42s -> %s\n", c.path, c.linter))
    else
      io.stderr:write(string.format("FAIL %-42s -> %s produced no diagnostics\n", c.path, c.linter))
      failed = failed + 1
    end
  end
end

io.write(string.format("\nresults: %d ok, %d skipped, %d failed\n", #CASES - failed - skipped, skipped, failed))

if failed > 0 then vim.cmd("cq " .. failed) end
