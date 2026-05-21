vim.g.mapleader = " "
vim.g.maplocalleader = ","

require("config.options")
require("config.filetypes").setup()
require("config.lazy")
require("config.keymaps")
require("config.autocmds")
require("config.commands")
require("config.debug")
pcall(require, "config.local")
