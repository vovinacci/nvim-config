-- Session restore with neo-tree open: :mksession saves the tree window's
-- buffer name, so loading the session leaves an empty placeholder buffer
-- named "neo-tree filesystem [1]". Neotree then failed with E95 when it
-- named its own buffer. The PersistenceLoadPost hook must clear it.
--
-- Run:
--   nvim --headless -c "luafile test/session_test.lua" -c "qa"
--
-- Exits nonzero (via vim.cmd("cq")) on failure so make / CI see it.
local function fail(msg)
  io.stderr:write("FAIL session-test: " .. msg .. "\n")
  vim.cmd("cq 1")
end

-- Same shape :mksession restores: a window showing an empty buffer that
-- only carries the tree's name.
vim.cmd("vsplit")
vim.cmd("enew")
local placeholder = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_name(placeholder, "neo-tree filesystem [1]")
vim.cmd("wincmd p")

local errors = {}
local notify = vim.notify
vim.notify = function(msg, level, ...)
  if level == vim.log.levels.ERROR then table.insert(errors, msg) end
  return notify(msg, level, ...)
end

vim.g.NEOTREE_WAS_OPEN = true
vim.api.nvim_exec_autocmds("User", { pattern = "PersistenceLoadPost" })

local function tree_buf()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].filetype == "neo-tree" then return buf end
  end
end

-- neo-tree renders on a debounce; give it time to open or to fail.
local opened = vim.wait(5000, function() return tree_buf() ~= nil end, 50)
vim.wait(300)

if #errors > 0 then
  fail(table.concat(errors, " | "))
elseif not opened then
  fail("neo-tree window did not open")
elseif vim.api.nvim_buf_is_valid(placeholder) then
  fail("placeholder buffer still exists")
else
  io.write("ok   session-test\n")
end
