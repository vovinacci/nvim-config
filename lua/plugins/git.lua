-- Git stack: gitsigns (in-buffer hunks, blame, stage/reset) + lazygit
-- (full TUI for branches, commits, rebases, anything beyond hunk-level).
--
-- IDE-refugee parity: JetBrains has Git tool windows for both inline
-- annotations and a global VCS view; gitsigns covers the first, lazygit
-- the second. <leader>g* groups them under one which-key namespace.
--
-- System binary: lazygit. Install via brew (`brew install lazygit`);
-- not in mason. README sysdeps tracks it.
return {
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      signs = {
        add = { text = "+" },
        change = { text = "~" },
        delete = { text = "_" },
        topdelete = { text = "‾" },
        changedelete = { text = "~" },
      },
      current_line_blame_opts = { delay = 500, virt_text_pos = "eol" },
      preview_config = { border = "rounded" },
      on_attach = function(bufnr)
        local gs = require("gitsigns")
        local map = function(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
        end

        map("n", "]h", function() gs.nav_hunk("next") end, "Git: next hunk")
        map("n", "[h", function() gs.nav_hunk("prev") end, "Git: prev hunk")

        map({ "n", "v" }, "<leader>gs", ":Gitsigns stage_hunk<CR>", "Git: stage hunk")
        map({ "n", "v" }, "<leader>gr", ":Gitsigns reset_hunk<CR>", "Git: reset hunk")
        map("n", "<leader>gS", gs.stage_buffer, "Git: stage buffer")
        map("n", "<leader>gu", gs.undo_stage_hunk, "Git: undo stage hunk")
        map("n", "<leader>gp", gs.preview_hunk, "Git: preview hunk")
        map("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "Git: blame line")
        map("n", "<leader>gB", gs.toggle_current_line_blame, "Git: toggle blame")
        map("n", "<leader>gd", gs.diffthis, "Git: diff this")
        map("n", "<leader>gD", function() gs.diffthis("~") end, "Git: diff this ~")
      end,
    },
  },
  {
    "kdheepak/lazygit.nvim",
    -- lazygit binary is a system dep (brew install lazygit); see README.
    cmd = { "LazyGit", "LazyGitConfig", "LazyGitCurrentFile", "LazyGitFilter" },
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>gg", "<cmd>LazyGit<CR>", desc = "Git: lazygit (float)" },
      { "<leader>gf", "<cmd>LazyGitCurrentFile<CR>", desc = "Git: lazygit (file)" },
    },
  },
}
