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

      -- Conditionally restore neo-tree: :mksession captures the tree
      -- window slot but neo-tree's own rendering does not survive
      -- restart. Snapshot the open-state at save time into an uppercase
      -- vim.g var (:h sessionoptions "globals" only saves G[A-Z][^a-z]+),
      -- then re-open Neotree on load only when the snapshot says so.
      local function neotree_visible()
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
          if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "neo-tree" then return true end
        end
        return false
      end

      local group = vim.api.nvim_create_augroup("PersistenceNeoTree", { clear = true })
      vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "PersistenceSavePre",
        callback = function() vim.g.NEOTREE_WAS_OPEN = neotree_visible() end,
      })
      vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "PersistenceLoadPost",
        callback = function()
          -- :mksession also saved the tree window's buffer name, so the
          -- session leaves an empty buffer called "neo-tree filesystem [1]";
          -- Neotree then fails with E95 naming its own buffer. Wipe these
          -- placeholders (a live tree buffer has filetype neo-tree).
          for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
            if name:find("^neo%-tree ") and vim.bo[buf].filetype ~= "neo-tree" then
              pcall(vim.api.nvim_buf_delete, buf, { force = true })
            end
          end
          if vim.g.NEOTREE_WAS_OPEN then pcall(vim.cmd, "Neotree show position=left") end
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
