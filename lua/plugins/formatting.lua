-- conform.nvim -- format on save with minimal diffs.
--
-- conform is the single formatter source. lua/plugins/lsp.lua's on_attach
-- disables documentFormattingProvider on every attaching LSP client except
-- LSP_FORMAT_WHITELIST (currently metals only) so there is no race
-- between LSP-side and conform-driven formatting. See docs/DESIGN.md
-- "Formatting policy".
--
-- Big-file invariant: format_on_save returns nil for vim.b.big_file buffers
-- so the BufWritePre hook short-circuits before invoking any formatter.
--
-- conform does not bundle formatter binaries: stylua / gofumpt / etc. come
-- from MASON_TOOLS in lsp.lua; rustfmt / terraform come from the system
-- toolchain. Missing-formatter behaviour: conform notifies once per
-- session and skips silently.
return {
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    keys = {
      {
        "<leader>lf",
        function() require("conform").format({ async = true, lsp_format = "never" }) end,
        mode = { "n", "v" },
        desc = "Format buffer/range",
      },
    },
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        go = { "goimports", "gofumpt" },
        sh = { "shfmt" },
        bash = { "shfmt" },
        zsh = { "shfmt" },
        yaml = { "prettier" },
        json = { "prettier" },
        markdown = { "prettier" },
        terraform = { "terraform_fmt" },
        -- scala/sbt: metals invokes scalafmt natively (per .scalafmt.conf).
        -- See LSP_FORMAT_WHITELIST in lua/plugins/lsp.lua.
        -- rust: rustfmt ships with the rustup toolchain (system), not
        -- mason. conform invokes it directly. Matches terraform_fmt
        -- pattern (system binary, conform-owned).
        rust = { "rustfmt" },
      },
      format_on_save = function(bufnr)
        if vim.b[bufnr].big_file then return end
        if not vim.bo[bufnr].modifiable then return end
        return { timeout_ms = 500, lsp_format = "never" }
      end,
      formatters = {
        shfmt = { prepend_args = { "-i", "2", "-ci" } },
      },
    },
  },
}
