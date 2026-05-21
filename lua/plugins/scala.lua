-- nvim-metals: Scala LSP via Metals. Standalone plugin (NOT mason-lspconfig
-- managed) because Metals needs richer InitOptions, DAP integration, and a
-- bespoke attach flow that mason-lspconfig's generic glue does not provide.
--
-- Metals binary itself is installed via mason (see MASON_TOOLS in lsp.lua);
-- nvim-metals picks it up off PATH. JDK 11+ must be present on the system
-- for the metals server to run -- see README sysdeps.
--
-- Formatting: on_attach in lsp.lua disables documentFormattingProvider for
-- all LSP clients (conform owns formatting). conform has scala -> scalafmt
-- mapping; scalafmt installed via mason-tool-installer.
--
-- Keymaps: the global LspAttach autocmd in lsp.lua applies the shared
-- on_attach (gd/gr/K/<leader>l*) to metals just like any other client.
-- Metals-specific commands stay on the :Metals ex namespace.
return {
  {
    "scalameta/nvim-metals",
    ft = { "scala", "sbt", "java" },
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      local metals = require("metals")
      local metals_config = metals.bare_config()

      metals_config.settings = {
        showImplicitArguments = true,
        showInferredType = true,
        excludedPackages = {
          "akka.actor.typed.javadsl",
          "com.github.swagger.akka.javadsl",
        },
      }
      metals_config.init_options.statusBarProvider = "off" -- fidget shows progress
      metals_config.tvp = { icons = { enabled = true } }

      -- Capabilities: fold in blink.cmp's enriched set when present, mirroring
      -- the pattern used in lsp.lua. pcall keeps Scala usable even if the
      -- completion plugin is removed -- LSP still works, no completion.
      local ok_blink, blink = pcall(require, "blink.cmp")
      if ok_blink then
        metals_config.capabilities = blink.get_lsp_capabilities(metals_config.capabilities)
      end

      local group = vim.api.nvim_create_augroup("nvim-metals", { clear = true })
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "scala", "sbt", "java" },
        group = group,
        callback = function()
          -- Big-file invariant: skip metals attach for huge buffers; the
          -- existing big_file autocmd already stops any other LSP client.
          if vim.b.big_file then return end
          metals.initialize_or_attach(metals_config)
        end,
      })
    end,
  },
}
