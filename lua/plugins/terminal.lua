return {
  {
    "akinsho/toggleterm.nvim",
    cmd = "ToggleTerm",
    keys = {
      { [[<C-\>]], desc = "Toggle terminal" },
      { "<leader>tt", "<cmd>ToggleTerm<CR>", desc = "Toggle terminal" },
      { "<leader>tb", "<cmd>ToggleTerm direction=horizontal size=15<CR>", desc = "Terminal: bottom" },
      { "<leader>tf", "<cmd>ToggleTerm direction=float<CR>", desc = "Terminal: float" },
      { "<leader>tv", "<cmd>ToggleTerm direction=vertical<CR>", desc = "Terminal: vertical" },
      -- Dedicated REPL/tool shells (one instance each, persist scrollback
      -- and process across toggles). sbt is the JetBrains "sbt shell" twin.
      {
        "<leader>ts",
        function()
          require("util.dedicated_terms").toggle("sbt", {
            cmd = "sbt",
            direction = "horizontal",
            display_name = "sbt",
            close_on_exit = false,
            hidden = true,
          })
        end,
        desc = "Terminal: sbt shell",
      },
    },
    opts = {
      open_mapping = [[<C-\>]],
      shell = vim.o.shell,
      -- Default direction: bottom horizontal dock (IDE-refugee expectation,
      -- matches JetBrains / VSCode). <leader>tf/tv switch to float / vertical.
      direction = "horizontal",
      -- persist_mode=false so re-entering a toggled terminal lands in
      -- Terminal mode (shell-ready), matching the IDE-refugee expectation
      -- that click/focus = type. Auto-startinsert in config/autocmds.lua
      -- handles non-toggleterm :terminal buffers.
      persist_mode = false,
      start_in_insert = true,
      size = function(term)
        if term.direction == "horizontal" then return 15 end
        if term.direction == "vertical" then return math.floor(vim.o.columns * 0.4) end
        return 0
      end,
      float_opts = { border = "rounded" },
      on_open = function(term)
        local opts = { buffer = term.bufnr, silent = true }
        vim.keymap.set("t", "<esc><esc>", [[<C-\><C-n>]], opts)
      end,
    },
  },
}
