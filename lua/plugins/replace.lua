-- grug-far -- project-wide find / replace with a live-preview buffer.
--
-- Fills the <leader>r which-key group. Replaces the
-- `:cdo s///g` workflow with a single-buffer UI that supports
-- per-match toggle, file-glob filters, regex, and a diff view
-- before apply.
--
-- Backend: ripgrep for search (already in sysdeps), grug-far falls
-- back through `sd` / `rg --replace` / sed for the write phase
-- depending on what is on PATH.
return {
  {
    "MagicDuck/grug-far.nvim",
    cmd = "GrugFar",
    keys = {
      { "<leader>rr", function() require("grug-far").open() end, desc = "Replace: open" },
      {
        "<leader>rw",
        function() require("grug-far").open({ prefills = { search = vim.fn.expand("<cword>") } }) end,
        desc = "Replace: word at cursor",
      },
      {
        "<leader>rb",
        function() require("grug-far").open({ prefills = { paths = vim.fn.expand("%") } }) end,
        desc = "Replace: current buffer only",
      },
      {
        "<leader>r",
        function() require("grug-far").with_visual_selection() end,
        mode = "v",
        desc = "Replace: visual selection",
      },
    },
    opts = {
      headerMaxWidth = 80,
    },
  },
}
