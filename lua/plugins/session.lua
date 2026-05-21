-- persistence.nvim -- per-cwd session save / restore.
--
-- Default behaviour: auto-saves on VimLeavePre. Auto-restores on
-- `nvim` invoked with NO arguments and no stdin -- so opening a file
-- directly (`nvim foo.scala`) or a directory (`nvim .`, which triggers
-- the dir-launch / neo-tree handler in lua/config/autocmds.lua) does
-- NOT clobber the user's intent with a stale session.
--
-- Sessions live in stdpath("state")/sessions/ keyed by cwd, so each
-- project remembers its own buffer / window / cursor layout.
--
-- IDE-refugee parity: JetBrains and VSCode reopen the last project
-- on bare launch; this mirrors that.
return {
  {
    "folke/persistence.nvim",
    event = "BufReadPre",
    opts = {},
    init = function()
      vim.api.nvim_create_autocmd("VimEnter", {
        group = vim.api.nvim_create_augroup("PersistenceAutoLoad", { clear = true }),
        nested = true,
        callback = function()
          if vim.fn.argc(-1) ~= 0 then return end
          if vim.g.SessionLoad == 1 then return end
          -- Skip when stdin was piped (e.g. `cat foo | nvim -`).
          if vim.fn.line2byte(1) ~= -1 then return end
          require("persistence").load()
        end,
      })
    end,
    keys = {
      { "<leader>qs", function() require("persistence").load() end, desc = "Session: load cwd" },
      { "<leader>qS", function() require("persistence").select() end, desc = "Session: select" },
      { "<leader>ql", function() require("persistence").load({ last = true }) end, desc = "Session: load last" },
      { "<leader>qd", function() require("persistence").stop() end, desc = "Session: stop saving" },
    },
  },
}
