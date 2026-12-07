-- The LSP servers and mason packages this config declares. Shared by
-- lua/plugins/lsp.lua (attach) and lua/config/mason_lock.lua (install and
-- lockfile), so mason-lock.json can be checked against exactly this set.
-- See docs/DESIGN.md "Bootstrap / update workflow".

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

-- Every non-LSP mason package the config needs: the binaries declared by
-- conform (formatters), nvim-lint (linters), standalone language plugins
-- and DAP adapters. LSP servers are in SERVERS above; their mason
-- package names come from mason-lspconfig's mapping. terraform_fmt skipped:
-- it ships with the terraform CLI, not as a separate mason package.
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
  -- registry (verified 2026-05-21); install coursier with the system package
  -- manager.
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

return { servers = SERVERS, tools = MASON_TOOLS }
