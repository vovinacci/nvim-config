return {
  {
    "nvim-tree/nvim-web-devicons",
    lazy = true,
  },

  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        theme = "catppuccin-mocha",
        globalstatus = true,
        component_separators = { left = "|", right = "|" },
        section_separators = { left = "", right = "" },
      },
      sections = {
        lualine_a = { "mode" },
        lualine_b = { "branch", "diff", "diagnostics" },
        lualine_c = { { "filename", path = 1 } },
        lualine_x = { "encoding", "fileformat", "filetype" },
        lualine_y = { "progress" },
        lualine_z = { "location" },
      },
    },
  },

  {
    "akinsho/bufferline.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    keys = {
      { "<S-h>", "<cmd>BufferLineCyclePrev<CR>", desc = "Prev buffer" },
      { "<S-l>", "<cmd>BufferLineCycleNext<CR>", desc = "Next buffer" },
      {
        "<leader>bd",
        function()
          local buf = vim.api.nvim_get_current_buf()
          if vim.bo[buf].filetype == "neo-tree" then
            vim.notify("Cannot delete from neo-tree window", vim.log.levels.WARN)
            return
          end
          if vim.bo[buf].modified then
            vim.notify("Buffer modified; :w to save or :bd! to discard", vim.log.levels.WARN)
            return
          end
          local listed = vim.tbl_filter(
            function(b) return vim.bo[b].buflisted and b ~= buf end,
            vim.api.nvim_list_bufs()
          )
          if #listed > 0 then
            vim.cmd("bprevious")
          else
            vim.cmd("enew")
          end
          pcall(vim.api.nvim_buf_delete, buf, { force = false })
        end,
        desc = "Delete buffer (keep split)",
      },
      { "<leader>bo", "<cmd>BufferLineCloseOthers<CR>", desc = "Close others" },
      { "<leader>bl", "<cmd>BufferLineCloseLeft<CR>", desc = "Close to left" },
      { "<leader>br", "<cmd>BufferLineCloseRight<CR>", desc = "Close to right" },
      { "<leader>bD", "<cmd>silent! bufdo bdelete<CR>", desc = "Close all" },
      { "<leader>bp", "<cmd>BufferLineTogglePin<CR>", desc = "Pin / unpin" },
      { "<leader>bP", "<cmd>BufferLinePick<CR>", desc = "Pick (letter)" },
      { "<leader>bX", "<cmd>BufferLinePickClose<CR>", desc = "Pick-close" },
      { "<leader>bn", "<cmd>enew<CR>", desc = "New buffer" },
      -- Position jumps: <leader>1..9. Single-chord access for the
      -- first nine pinned/visible buffers (matches JetBrains Cmd-1..9).
      { "<leader>1", "<cmd>BufferLineGoToBuffer 1<CR>", desc = "Buffer 1" },
      { "<leader>2", "<cmd>BufferLineGoToBuffer 2<CR>", desc = "Buffer 2" },
      { "<leader>3", "<cmd>BufferLineGoToBuffer 3<CR>", desc = "Buffer 3" },
      { "<leader>4", "<cmd>BufferLineGoToBuffer 4<CR>", desc = "Buffer 4" },
      { "<leader>5", "<cmd>BufferLineGoToBuffer 5<CR>", desc = "Buffer 5" },
      { "<leader>6", "<cmd>BufferLineGoToBuffer 6<CR>", desc = "Buffer 6" },
      { "<leader>7", "<cmd>BufferLineGoToBuffer 7<CR>", desc = "Buffer 7" },
      { "<leader>8", "<cmd>BufferLineGoToBuffer 8<CR>", desc = "Buffer 8" },
      { "<leader>9", "<cmd>BufferLineGoToBuffer 9<CR>", desc = "Buffer 9" },
    },
    opts = {
      options = {
        diagnostics = "nvim_lsp",
        always_show_bufferline = true,
        offsets = {
          { filetype = "neo-tree", text = "Explorer", separator = true },
        },
      },
    },
  },

  {
    "Bekaboo/dropbar.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {},
  },

  {
    "kevinhwang91/nvim-ufo",
    event = { "BufReadPost", "BufNewFile" },
    dependencies = { "kevinhwang91/promise-async" },
    init = function()
      vim.opt.foldcolumn = "1"
      vim.opt.foldlevel = 99
      vim.opt.foldlevelstart = 99
      vim.opt.foldenable = true
    end,
    opts = {
      provider_selector = function() return { "treesitter", "indent" } end,
    },
    keys = {
      { "zR", function() require("ufo").openAllFolds() end, desc = "Open all folds" },
      { "zM", function() require("ufo").closeAllFolds() end, desc = "Close all folds" },
    },
  },
}
