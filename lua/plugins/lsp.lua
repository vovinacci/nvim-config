-- LSP stack: mason + mason-lspconfig (v2 API) + lspconfig + fidget + outline.
--
-- SERVERS (mason-lspconfig-managed) and MASON_TOOLS (every non-LSP mason
-- package) live in lua/config/packages.lua. Standalone-plugin servers
-- (metals, rustaceanvim) live in their own files and MUST NOT appear in
-- SERVERS or both attach paths would race for the same buffer. See docs/DESIGN.md "LSP setup".
--
-- Big-file invariant (docs/DESIGN.md "Big-file invariants"):
-- lua/config/autocmds.lua detaches LSP via vim.lsp.stop_client for
-- vim.b.big_file buffers; no additional guard needed here.

local packages = require("config.packages")
local SERVERS = packages.servers

local INLAY_HINT_FILETYPES = {
  go = true,
  lua = true,
  rust = true,
  scala = true,
}

-- LSP clients allowed to keep their own formatting capability. conform owns
-- formatting for everything else; these clients own a formatter conform
-- cannot drive from mason (e.g. scalafmt is invoked by metals directly and
-- has no mason package).
local LSP_FORMAT_WHITELIST = {
  metals = true,
}

local function on_attach(client, bufnr)
  -- Punch-list #5: conform.nvim is the single formatter (3b). Disable LSP
  -- formatting so users do not get LSP-formatted writes, except for clients
  -- on LSP_FORMAT_WHITELIST.
  if not LSP_FORMAT_WHITELIST[client.name] then
    client.server_capabilities.documentFormattingProvider = false
    client.server_capabilities.documentRangeFormattingProvider = false
  end

  if INLAY_HINT_FILETYPES[vim.bo[bufnr].filetype] and client:supports_method("textDocument/inlayHint") then
    pcall(vim.lsp.inlay_hint.enable, true, { bufnr = bufnr })
  end

  if client:supports_method("textDocument/documentHighlight") then
    local hl_group = vim.api.nvim_create_augroup("LspDocHl_" .. bufnr, { clear = true })
    vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
      group = hl_group,
      buffer = bufnr,
      callback = function() pcall(vim.lsp.buf.document_highlight) end,
    })
    vim.api.nvim_create_autocmd("CursorMoved", {
      group = hl_group,
      buffer = bufnr,
      callback = function() pcall(vim.lsp.buf.clear_references) end,
    })
  end

  local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc, silent = true })
  end
  map("n", "gd", vim.lsp.buf.definition, "LSP: definition")
  map("n", "gD", vim.lsp.buf.declaration, "LSP: declaration")
  map("n", "gr", vim.lsp.buf.references, "LSP: references")
  map("n", "gi", vim.lsp.buf.implementation, "LSP: implementation")
  map("n", "K", vim.lsp.buf.hover, "LSP: hover")
  map({ "n", "v" }, "<leader>la", vim.lsp.buf.code_action, "LSP: code action")
  map("n", "<leader>lR", vim.lsp.buf.rename, "LSP: rename")
  -- Definition / references are covered by vim-standard bare `gd` / `gr`
  -- (mapped above); no <leader>l alias needed.
  map("n", "<leader>lh", function()
    local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
    vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
  end, "LSP: toggle inlay hints")
end

return {
  {
    "mason-org/mason.nvim",
    cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonLog", "MasonUninstall" },
    build = ":MasonUpdate",
    opts = {
      ui = { border = "rounded", icons = { package_installed = "v", package_pending = "*", package_uninstalled = "x" } },
    },
    config = function(_, opts)
      require("mason").setup(opts)
      -- A fresh clone gets its packages without `make bootstrap`: install
      -- whatever differs from mason-lock.json, at the locked version. Never
      -- writes the lockfile. Headless runs (make targets, CI) restore
      -- explicitly and must not race a background install.
      if #vim.api.nvim_list_uis() > 0 then vim.defer_fn(function() require("config.mason_lock").restore() end, 3000) end
    end,
  },
  {
    "mason-org/mason-lspconfig.nvim",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim",
      "neovim/nvim-lspconfig",
      "b0o/schemastore.nvim",
    },
    config = function()
      require("mason-lspconfig").setup({
        -- Installs come from mason-lock.json only (lua/config/mason_lock.lua).
        ensure_installed = {},
      })

      local lsp_attach_group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true })
      vim.api.nvim_create_autocmd("LspAttach", {
        group = lsp_attach_group,
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client then on_attach(client, args.buf) end
        end,
      })

      -- Capabilities: merge nvim defaults with blink.cmp's enriched set when
      -- the completion plugin is present. pcall keeps lsp.lua functional if
      -- completion.lua is removed -- LSP still works, just no completion.
      local caps = vim.lsp.protocol.make_client_capabilities()
      local ok_blink, blink = pcall(require, "blink.cmp")
      if ok_blink then caps = blink.get_lsp_capabilities(caps, false) end

      -- Schemastore catalogs -- lazy-loaded here so the heavy module loads
      -- only when LSP actually engages, not at plugin spec time.
      local ok_ss, schemastore = pcall(require, "schemastore")
      if ok_ss then
        SERVERS.jsonls.settings = SERVERS.jsonls.settings or {}
        SERVERS.jsonls.settings.json = SERVERS.jsonls.settings.json or {}
        SERVERS.jsonls.settings.json.schemas = schemastore.json.schemas()
        SERVERS.yamlls.settings.yaml.schemas = schemastore.yaml.schemas()
      end

      -- v2 API: vim.lsp.config + vim.lsp.enable. Not setup_handlers (legacy).
      for name, cfg in pairs(SERVERS) do
        cfg.capabilities = caps
        vim.lsp.config(name, cfg)
        vim.lsp.enable(name)
      end
    end,
  },
  {
    "neovim/nvim-lspconfig",
    lazy = true,
  },
  {
    "j-hui/fidget.nvim",
    event = "LspAttach",
    opts = {
      progress = {
        display = { progress_icon = { pattern = "dots", period = 1 } },
      },
      notification = {
        window = { winblend = 0, border = "rounded" },
      },
    },
  },
  {
    "hedyhli/outline.nvim",
    cmd = { "Outline", "OutlineOpen" },
    keys = {
      { "<leader>o", "<cmd>Outline<CR>", desc = "Toggle outline" },
    },
    opts = {
      outline_window = { width = 25, relative_width = false },
      symbol_folding = { autofold_depth = 2 },
    },
  },
}
