-- neotest -- unified test runner across languages. Fills the
-- <leader>T which-key group with run / debug / summary / output
-- controls.
--
-- Adapters bundled here:
--   neotest-golang  -- Go test discovery + run + DAP (delve) debug.
--
-- Adapters intentionally NOT bundled:
--   Rust   -- rustaceanvim already exposes test runners via
--             :RustLsp runnables and :RustLsp testables; adding
--             neotest-rust duplicates surfaces.
--   Scala  -- neotest-scala is sparsely maintained; nvim-metals'
--             :MetalsRunDoctor / built-in test workflow covers the
--             common case until that changes.
return {
  {
    "nvim-neotest/neotest",
    dependencies = {
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      "fredrikaverpil/neotest-golang",
    },
    keys = {
      { "<leader>Tt", function() require("neotest").run.run() end, desc = "Test: nearest" },
      { "<leader>TT", function() require("neotest").run.run(vim.fn.expand("%")) end, desc = "Test: file" },
      {
        "<leader>Ta",
        function() require("neotest").run.run(vim.fn.getcwd()) end,
        desc = "Test: project (all)",
      },
      { "<leader>Tr", function() require("neotest").run.run_last() end, desc = "Test: run last" },
      { "<leader>Tx", function() require("neotest").run.stop() end, desc = "Test: stop" },
      {
        "<leader>Td",
        function() require("neotest").run.run({ strategy = "dap" }) end,
        desc = "Test: debug nearest (DAP)",
      },
      { "<leader>Ts", function() require("neotest").summary.toggle() end, desc = "Test: toggle summary" },
      {
        "<leader>To",
        function() require("neotest").output.open({ enter = true }) end,
        desc = "Test: open output",
      },
      {
        "<leader>TO",
        function() require("neotest").output_panel.toggle() end,
        desc = "Test: toggle output panel",
      },
    },
    config = function()
      require("neotest").setup({
        adapters = {
          require("neotest-golang")({
            dap_go_enabled = true,
          }),
        },
        quickfix = { open = false },
        status = { signs = true, virtual_text = true },
        output = { open_on_run = false },
        summary = { animated = false },
      })
    end,
  },
}
