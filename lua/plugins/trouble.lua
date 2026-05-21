-- trouble.nvim -- aggregated diagnostics / quickfix / LSP results pane.
--
-- Replaces the multiple half-baked surfaces (raw :copen, scattered LSP
-- floats, no symbols outline parallel) with one consistent drawer. The
-- <leader>x group was already reserved in which-key (editor.lua); this
-- fills it.
--
-- All entry points use the v3 `Trouble <mode> toggle` command form so
-- repeated chord presses dismiss the pane instead of toggling focus.
return {
  {
    "folke/trouble.nvim",
    cmd = { "Trouble" },
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle<CR>", desc = "Trouble: diagnostics (workspace)" },
      { "<leader>xd", "<cmd>Trouble diagnostics toggle filter.buf=0<CR>", desc = "Trouble: diagnostics (buffer)" },
      { "<leader>xs", "<cmd>Trouble symbols toggle focus=false<CR>", desc = "Trouble: symbols" },
      {
        "<leader>xr",
        "<cmd>Trouble lsp toggle focus=false win.position=right<CR>",
        desc = "Trouble: LSP refs/defs/impls",
      },
      { "<leader>xq", "<cmd>Trouble qflist toggle<CR>", desc = "Trouble: quickfix" },
      { "<leader>xl", "<cmd>Trouble loclist toggle<CR>", desc = "Trouble: loclist" },
    },
    opts = {},
  },
}
