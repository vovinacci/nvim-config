-- Dedicated long-lived terminals (sbt shell, future REPLs).
--
-- toggleterm's Terminal:new() creates a fresh terminal on each call. For
-- IDE-style "tool tabs" (a persistent sbt REPL you toggle in/out), we need
-- ONE instance per name. This module memoises by name so repeated toggles
-- reuse the same shell process and scrollback.
local M = {}

local cache = {}

function M.get(name, opts)
  if not cache[name] then
    local Terminal = require("toggleterm.terminal").Terminal
    cache[name] = Terminal:new(opts)
  end
  return cache[name]
end

function M.toggle(name, opts)
  M.get(name, opts):toggle()
end

return M
