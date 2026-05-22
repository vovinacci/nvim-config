-- Bootstrap lazy.nvim. Plugin specs are imported from lua/plugins/ via
-- the lazy.setup() spec block at the bottom of this file. See
-- docs/DESIGN.md "Module layout" and "Lazy-loading discipline".
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  -- Clone the default branch (main). lazy.nvim dropped its `stable`
  -- branch; pinning to a missing branch makes `git clone` fail. The
  -- exact revision is enforced afterwards by lazy-lock.json via
  -- `:Lazy restore`, so cloning the moving branch tip is harmless.
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    lazyrepo,
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

local ok, lazy = pcall(require, "lazy")
if not ok then
  vim.notify("lazy.nvim not installed. Run: make install", vim.log.levels.WARN)
  return
end

lazy.setup({
  spec = { { import = "plugins" } },
  install = { missing = true },
  checker = { enabled = false },
  change_detection = { notify = false },
})
