-- Neovim configuration (Lua migration of the original Vimscript setup).
-- Keep startup deterministic: no network installation is attempted automatically.
if vim.fn.has('nvim-0.8') == 0 then
  error('This configuration requires Neovim 0.8.0 or newer')
end

-- Set leaders before loading any module that defines mappings.
vim.g.mapleader = ' '
vim.g.maplocalleader = '\\'

-- The built-in Lua loader improves startup time on supported Neovim versions.
if vim.loader and vim.loader.enable then vim.loader.enable() end

local config = vim.fn.stdpath('config')

-- Machine-specific settings are intentionally loaded before plugin startup.
local machine = config .. '/_machine_specific.lua'
local machine_default = config .. '/default_configs/_machine_specific_default.lua'
local machine_just_created = false
if vim.fn.filereadable(machine) == 0 and vim.fn.filereadable(machine_default) == 1 then
  vim.fn.writefile(vim.fn.readfile(machine_default), machine)
  machine_just_created = true
end
if vim.fn.filereadable(machine) == 1 then
  dofile(machine)
end

-- The original init.vim downloaded vim-plug on first run. autoload/plug.vim is
-- committed to this repository, so instead of mutating the machine we only
-- tell the user what to do when the file is missing.
if vim.fn.filereadable(config .. '/autoload/plug.vim') == 0 then
  vim.notify('vim-plug is missing: download autoload/plug.vim from https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim and run :PlugInstall', vim.log.levels.WARN)
end

require('config.options')
require('config.keymaps')
require('config.snippets')
require('config.functions')

local user_group = vim.api.nvim_create_augroup('youshyee_user', { clear = true })
vim.api.nvim_create_autocmd('FileType', {
  group = user_group,
  pattern = { 'markdown', 'tex', 'plaintex' },
  callback = function()
    vim.opt_local.spell = true
  end,
})
-- Do not change the working directory when switching buffers. The rooter
-- plugin handles project roots, while keeping cwd stable makes shell commands
-- and terminal sessions predictable.

require('config.plugins')
-- terminal key timing is re-asserted after plugin startup so leader and
-- terminal mappings are stable (terminus used to lower ttimeoutlen to 10).
vim.opt.timeout = true
vim.opt.timeoutlen = 500
vim.opt.ttimeout = true
vim.opt.ttimeoutlen = 50
-- Coc restores comment formatting flag during startup in the Vimscript baseline.
vim.opt.formatoptions:append('c')

local colorscheme_ok = pcall(vim.cmd, 'colorscheme gruvbox')
if not colorscheme_ok then
  vim.notify('colorscheme gruvbox is unavailable; using the default colorscheme', vim.log.levels.WARN)
end
vim.api.nvim_set_hl(0, 'NonText', { ctermfg = 'gray', fg = 'grey10' })
vim.cmd('nohlsearch')

-- Open the machine-specific file when it has just been created, like the
-- original init.vim did.
if machine_just_created then
  vim.cmd('edit ' .. vim.fn.fnameescape(machine))
end
