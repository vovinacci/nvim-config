-- LSP stack: mason + mason-lspconfig (v2 API) + lspconfig + fidget + outline.
--
-- This file owns SERVERS (mason-lspconfig-managed) and MASON_TOOLS (every
-- non-LSP mason package). Standalone-plugin servers (metals, rustaceanvim)
-- live in their own files and MUST NOT appear in SERVERS or both attach
-- paths would race for the same buffer. See docs/DESIGN.md "LSP setup".
--
-- Big-file invariant (docs/DESIGN.md "Big-file invariants"):
-- lua/config/autocmds.lua detaches LSP via vim.lsp.stop_client for
-- vim.b.big_file buffers; no additional guard needed here.
local SERVERS = {
  lua_ls = {
    settings = {
      Lua = {
        runtime = { version = "LuaJIT" },
        diagnostics = { globals = { "vim" } },
        workspace = {
          library = vim.api.nvim_get_runtime_file("", true),
          checkThirdParty = false,
        },
        telemetry = { enable = false },
        format = { enable = false },
      },
    },
  },
  gopls = {
    settings = {
      gopls = {
        hints = {
          assignVariableTypes = true,
          compositeLiteralFields = true,
          compositeLiteralTypes = true,
          constantValues = true,
          functionTypeParameters = true,
          parameterNames = true,
          rangeVariableTypes = true,
        },
        analyses = { unusedparams = true, shadow = true },
        staticcheck = true,
      },
    },
  },
  yamlls = {
    -- Exclude "helm" filetype: helm templates contain Go template syntax
    -- ({{ .Values.foo }}) that yamlls reports as parse errors. The helm
    -- ft is set by lua/config/filetypes.lua and styled by ftplugin/helm.lua.
    filetypes = { "yaml" },
    settings = {
      yaml = {
        keyOrdering = false,
        format = { enable = false },
        -- Disable yamlls' own schemastore fetch -- schemastore.nvim populates
        -- yaml.schemas in mason-lspconfig config() to avoid double-fetching.
        schemaStore = { enable = false, url = "" },
      },
    },
  },
  jsonls = {
    settings = {
      json = {
        -- schemas table populated lazily in mason-lspconfig config() so
        -- schemastore is loaded only when LSP actually attaches.
        validate = { enable = true },
      },
    },
  },
  bashls = {},
  terraformls = {},
  dockerls = {},
  taplo = {},
}

local INLAY_HINT_FILETYPES = {
  go = true,
  lua = true,
  rust = true,
  scala = true,
}

-- Mason packages auto-installed by mason-tool-installer on first launch.
-- Aggregates the binaries declared by conform (formatters), nvim-lint
-- (linters), and standalone language plugins (metals). LSP servers in
-- SERVERS are NOT listed here -- mason-lspconfig handles those via
-- ensure_installed. terraform_fmt skipped: it ships with the terraform
-- CLI, not as a separate mason package.
local MASON_TOOLS = {
  -- formatters (conform). scalafmt intentionally excluded: not in mason
  -- registry. metals invokes scalafmt natively when .scalafmt.conf exists
  -- in the project, so on_attach whitelists metals from the "conform owns
  -- formatting" rule.
  "stylua",
  "gofumpt",
  "goimports",
  "shfmt",
  "prettier",
  -- linters (nvim-lint). yamllint excluded: it is a Python tool that
  -- requires Python >= 3.10 (mason fails on macOS-stock 3.9.6). See
  -- "Tool installation policy" in README -- Python/JVM tools live on
  -- the system side.
  "shellcheck",
  "hadolint",
  "golangci-lint",
  "tflint",
  -- Scala / metals: neither `metals` nor `coursier` is in the mason
  -- registry (verified 2026-05-21). Install via system pkg manager:
  --   brew install coursier
  -- nvim-metals' :MetalsInstall (or first attach) uses coursier to
  -- fetch metals jars into its own cache (~/.cache/coursier/...).

  -- Rust: rust-analyzer is mason-installable. rustfmt is NOT in mason
  -- (verified) and ships with rustup; conform invokes it directly.
  "rust-analyzer",
  -- DAP adapters: delve drives the Go debugger via nvim-dap-go;
  -- codelldb drives Rust (rustaceanvim picks it off mason's bin dir).
  -- Scala debugging is provided by nvim-metals natively, no mason
  -- package required.
  "delve",
  "codelldb",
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
  map("n", "<leader>ld", vim.lsp.buf.definition, "LSP: definition")
  map("n", "<leader>lr", vim.lsp.buf.references, "LSP: references")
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
  },
  {
    -- Single source of truth for non-LSP mason packages. Runs on startup
    -- (run_on_start=true) so a fresh clone gets every formatter/linter/
    -- standalone-LSP without manual :MasonInstall ceremony. LSP servers in
    -- SERVERS are auto-installed by mason-lspconfig separately.
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      ensure_installed = MASON_TOOLS,
      auto_update = false,
      run_on_start = true,
      start_delay = 3000,
    },
  },
  {
    -- mason-lock.json mirrors lazy-lock.json for mason packages: pins
    -- mason-installed binary versions for reproducibility across machines.
    -- Auto-locks on every :MasonInstall* / :MasonUpdate. Lockfile lives in
    -- repo root (stdpath("config") resolves to repo via ~/.config/nvim
    -- symlink). Commit mason-lock.json alongside source.
    "zapling/mason-lock.nvim",
    dependencies = { "mason-org/mason.nvim" },
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      lockfile_path = vim.fn.stdpath("config") .. "/mason-lock.json",
    },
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
        ensure_installed = vim.tbl_keys(SERVERS),
        automatic_installation = false,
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
