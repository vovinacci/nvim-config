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
      if ok_blink then metals_config.capabilities = blink.get_lsp_capabilities(metals_config.capabilities) end

      -- coursier is required to bootstrap metals. On a fresh clone
      -- mason-tool-installer is still downloading it in the background when
      -- the first Scala buffer opens; calling initialize_or_attach early
      -- produces the "you don't have Coursier installed" warning from
      -- nvim-metals. Retry-poll for up to ~60s before giving up.
      local function coursier_available() return vim.fn.executable("cs") == 1 or vim.fn.executable("coursier") == 1 end

      local function attach_when_ready(bufnr)
        if coursier_available() then
          metals.initialize_or_attach(metals_config)
          return
        end
        local attempts = 0
        local timer = vim.uv.new_timer()
        timer:start(
          2000,
          2000,
          vim.schedule_wrap(function()
            attempts = attempts + 1
            if coursier_available() then
              timer:stop()
              timer:close()
              if vim.api.nvim_buf_is_valid(bufnr) then
                vim.api.nvim_buf_call(bufnr, function() metals.initialize_or_attach(metals_config) end)
              end
            elseif attempts > 30 then
              timer:stop()
              timer:close()
              vim.notify(
                "nvim-metals: coursier still missing after 60s. Run :Mason and check the coursier package.",
                vim.log.levels.WARN
              )
            end
          end)
        )
      end

      local group = vim.api.nvim_create_augroup("nvim-metals", { clear = true })
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "scala", "sbt", "java" },
        group = group,
        callback = function(args)
          -- Big-file invariant: skip metals attach for huge buffers; the
          -- existing big_file autocmd already stops any other LSP client.
          if vim.b.big_file then return end
          attach_when_ready(args.buf)
        end,
      })
    end,
  },
}
