-- rustaceanvim: Rust development via rust-analyzer with bespoke
-- code-action / runnable / inlay-hint UX that plain lspconfig cannot
-- match. Standalone plugin (NOT mason-lspconfig managed). The plugin
-- owns the LSP attach flow itself; rust-analyzer must not be added to
-- SERVERS in lua/plugins/lsp.lua or both will fight for the buffer.
--
-- Binaries:
--   rust-analyzer -- mason (MASON_TOOLS in lsp.lua)
--   rustfmt       -- rustup component (system); conform invokes it via
--                    formatters_by_ft.rust. Same pattern as terraform_fmt.
--
-- Keymaps: the global LspAttach autocmd in lsp.lua applies the shared
-- on_attach (gd/gr/K/<leader>l*) when rustaceanvim attaches rust-analyzer.
-- rustaceanvim's own :RustLsp namespace covers Rust-specific actions.
return {
  {
    "mrcjkb/rustaceanvim",
    version = "^7", -- semver pin per the plugin's release strategy
    ft = { "rust" },
    config = function()
      local caps = vim.lsp.protocol.make_client_capabilities()
      local ok_blink, blink = pcall(require, "blink.cmp")
      if ok_blink then
        caps = blink.get_lsp_capabilities(caps, false)
      end

      vim.g.rustaceanvim = {
        server = {
          capabilities = caps,
          default_settings = {
            ["rust-analyzer"] = {
              -- clippy on save replaces the default `cargo check`. Slower
              -- but catches lints the LSP would otherwise miss.
              check = { command = "clippy" },
              cargo = { allFeatures = true, loadOutDirsFromCheck = true },
              procMacro = { enable = true },
              inlayHints = {
                bindingModeHints = { enable = false },
                chainingHints = { enable = true },
                closingBraceHints = { enable = true, minLines = 25 },
                closureReturnTypeHints = { enable = "never" },
                lifetimeElisionHints = { enable = "never" },
                parameterHints = { enable = true },
                reborrowHints = { enable = "never" },
                renderColons = true,
                typeHints = { enable = true },
              },
            },
          },
        },
      }
    end,
  },
}
