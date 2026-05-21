-- Headless filetype-detection smoke check.
--
-- Run:
--   nvim --headless -u NONE \
--     -c "luafile test/ft_detect.lua" -c "qa"
--
-- Bypasses init.lua / lazy.nvim entirely: loads only config.filetypes so
-- the test stays fast (<50ms) and independent of plugin install state.
-- Exits nonzero (via vim.cmd("cq")) on any mismatch so make / CI see failure.
package.path = "./lua/?.lua;./lua/?/init.lua;" .. package.path
require("config.filetypes").setup()

-- Use vim.filetype.match (pure function) instead of :edit + &ft so the
-- test does not require `filetype on` (skipped under -u NONE).
local cases = {
  { "test/fixtures/helm/mychart/templates/svc.yaml", "helm" },
  { "test/fixtures/helm/mychart/templates/_helpers.tpl", "helm" },
  { "test/fixtures/helm/mychart/values.yaml", "yaml" },
}

local failed = 0
for _, c in ipairs(cases) do
  local path, want = c[1], c[2]
  local got = vim.filetype.match({ filename = vim.fn.fnamemodify(path, ":p") })
  if got ~= want then
    io.stderr:write(string.format("FAIL %s: want=%s got=%s\n", path, want, tostring(got)))
    failed = failed + 1
  else
    io.write(string.format("ok   %s ft=%s\n", path, got))
  end
end

if failed > 0 then
  vim.cmd("cq " .. failed)
end
