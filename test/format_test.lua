-- Headless formatter test.
--
-- For each (fixture, formatter): open the fixture in a scratch
-- buffer, snapshot the text, invoke conform synchronously, and
-- assert the buffer text changed. Detects:
--   - conform's formatters_by_ft mapping missing or wrong
--   - formatter binary missing on PATH (conform.get_formatter_info
--     resolves via mason bin too)
--   - formatter ran but produced no diff (would still be OK if the
--     fixture were already-formatted, but ours are intentionally
--     malformed)
-- SKIPs when the formatter binary is unavailable so a fresh clone
-- can run `make test` cleanly before `make bootstrap`.
local ok_lazy, lazy = pcall(require, "lazy")
if ok_lazy then lazy.load({ plugins = { "mason.nvim", "conform.nvim" } }) end

local CASES = {
  { path = "test/fixtures/bad-fmt/bad.lua", ft = "lua", formatter = "stylua" },
  { path = "test/fixtures/bad-fmt/bad.go", ft = "go", formatter = "gofumpt" },
  { path = "test/fixtures/bad-fmt/bad.sh", ft = "bash", formatter = "shfmt" },
  { path = "test/fixtures/bad-fmt/bad.json", ft = "json", formatter = "prettier" },
}

local function formatter_available(name, bufnr)
  local info = require("conform").get_formatter_info(name, bufnr)
  return info and info.available
end

local function read_buffer(bufnr) return table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n") end

local failed, skipped = 0, 0
for _, c in ipairs(CASES) do
  -- Scratch buffer: open fixture but never write back to disk so the
  -- repo fixture stays malformed.
  vim.cmd("edit " .. vim.fn.fnameescape(c.path))
  vim.bo.filetype = c.ft
  local bufnr = vim.api.nvim_get_current_buf()

  if not formatter_available(c.formatter, bufnr) then
    io.write(string.format("SKIP %-42s -> %s (binary missing)\n", c.path, c.formatter))
    skipped = skipped + 1
  else
    local before = read_buffer(bufnr)
    require("conform").format({ bufnr = bufnr, async = false, timeout_ms = 5000, lsp_format = "never" })
    local after = read_buffer(bufnr)
    if before == after then
      io.stderr:write(string.format("FAIL %-42s -> %s did not change buffer\n", c.path, c.formatter))
      failed = failed + 1
    else
      io.write(string.format("ok   %-42s -> %s\n", c.path, c.formatter))
    end
    -- Discard scratch edits so the fixture stays bad.
    vim.cmd("edit!")
  end
end

io.write(string.format("\nresults: %d ok, %d skipped, %d failed\n", #CASES - failed - skipped, skipped, failed))

if failed > 0 then vim.cmd("cq " .. failed) end
