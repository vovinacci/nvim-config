-- Filetype detection extensions.
--
-- Helm chart files masquerade as YAML but contain Go template syntax
-- ({{ .Values.foo }}) that breaks yamlls and yamllint. Forward-compat
-- gate already in plugins/lsp.lua: yamlls filetypes = { "yaml" } only.
-- nvim-lint linters_by_ft.yaml likewise skips helm ft.
--
-- Detection rules:
--   *.tpl                                  -> helm
--   <chart>/templates/**/*.{yaml,yml}      -> helm (Chart.yaml at chart root)
-- values*.yaml stays YAML (schemastore handles).
local M = {}

local function is_helm_template(path)
  local dir = vim.fs.dirname(path)
  if not dir then return false end
  -- Walk up looking for Chart.yaml; bail if we cross out of a templates/ tree.
  local saw_templates = false
  while dir and dir ~= "/" and dir ~= "" do
    local base = vim.fs.basename(dir)
    if base == "templates" then saw_templates = true end
    local chart = dir .. "/Chart.yaml"
    if vim.uv.fs_stat(chart) then
      return saw_templates
    end
    local parent = vim.fs.dirname(dir)
    if parent == dir then break end
    dir = parent
  end
  return false
end

function M.setup()
  vim.filetype.add({
    extension = {
      tpl = "helm",
    },
    pattern = {
      [".*%.ya?ml"] = function(path)
        if is_helm_template(path) then return "helm" end
      end,
    },
  })
end

return M
