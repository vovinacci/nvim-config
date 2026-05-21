-- nvim-dap stack: core + UI + virtual-text + per-language adapters.
--
-- The <leader>d group was already reserved in which-key; this fills
-- it with the standard step/continue/breakpoint set plus the dap-ui
-- toggle.
--
-- Adapters by language (verified against the on-disk mason registry):
--   Go      -- nvim-dap-go wires the `delve` mason package.
--   Rust    -- rustaceanvim already integrates `codelldb`; no extra
--              spec needed here (it pulls the binary off the mason bin
--              dir; we only have to ensure codelldb is in MASON_TOOLS).
--   Scala   -- nvim-metals brings its own DAP integration when
--              nvim-dap is present, so simply loading dap here is
--              enough.
return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "theHamsta/nvim-dap-virtual-text",
    },
    keys = {
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "DAP: toggle breakpoint" },
      {
        "<leader>dB",
        function() require("dap").set_breakpoint(vim.fn.input("Condition: ")) end,
        desc = "DAP: conditional breakpoint",
      },
      { "<leader>dc", function() require("dap").continue() end, desc = "DAP: continue" },
      { "<leader>di", function() require("dap").step_into() end, desc = "DAP: step into" },
      { "<leader>do", function() require("dap").step_over() end, desc = "DAP: step over" },
      { "<leader>dO", function() require("dap").step_out() end, desc = "DAP: step out" },
      { "<leader>dr", function() require("dap").repl.open() end, desc = "DAP: open REPL" },
      { "<leader>dl", function() require("dap").run_last() end, desc = "DAP: run last" },
      { "<leader>dt", function() require("dap").terminate() end, desc = "DAP: terminate" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "DAP: toggle UI" },
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")
      dapui.setup({})
      require("nvim-dap-virtual-text").setup({})

      dap.listeners.before.attach.dapui_config = function() dapui.open() end
      dap.listeners.before.launch.dapui_config = function() dapui.open() end
      dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
      dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

      -- Breakpoint signs in the gutter so the cursor location is clear.
      local sign = vim.fn.sign_define
      sign("DapBreakpoint", { text = "●", texthl = "DiagnosticError", numhl = "" })
      sign("DapBreakpointCondition", { text = "◐", texthl = "DiagnosticWarn", numhl = "" })
      sign("DapLogPoint", { text = "◆", texthl = "DiagnosticInfo", numhl = "" })
      sign("DapStopped", { text = "→", texthl = "DiagnosticOk", numhl = "" })
    end,
  },
  {
    "leoluz/nvim-dap-go",
    ft = "go",
    dependencies = { "mfussenegger/nvim-dap" },
    opts = {},
    -- :DapGoDebugTest is exposed via the plugin; <leader>Td (neotest +
    -- DAP strategy) is the unified entry point that covers Go too, so
    -- no need for a Go-specific keymap here.
  },
}
