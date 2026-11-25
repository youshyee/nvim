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

-- Disable unused built-in Vim runtime plugins before startup (ranger replaces netrw).
for _, builtin in ipairs({
  'netrw', 'netrwPlugin', '2html_plugin', 'tutor_mode_plugin',
  'getscript', 'getscriptPlugin', 'vimball', 'vimballPlugin',
  'logipat', 'rrhelper',
}) do
  vim.g['loaded_' .. builtin] = 1
end

-- Keep an empty FileExplorer augroup so ranger.vim's VimEnter
-- `silent! autocmd! FileExplorer` does not set v:errmsg = E216.
vim.api.nvim_create_augroup('FileExplorer', { clear = true })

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
require('config.indent')
require('config.ime')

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

local colorscheme_ok = pcall(vim.cmd, 'colorscheme gruvbox')
if not colorscheme_ok then
  vim.notify('colorscheme gruvbox is unavailable; using the default colorscheme', vim.log.levels.WARN)
end
vim.api.nvim_set_hl(0, 'NonText', { ctermfg = 'gray', fg = 'grey10' })
vim.cmd('nohlsearch')

-- Open the machine-specific file when it has just been created. This deliberately
-- deviates from init.vim in two ways. First, the opening is deferred to VimEnter:
-- editing a .lua buffer during config load installs the lua ftplugin's window-local
-- 'formatoptions', and vim-polyglot's global `set formatoptions+=j` then copies that
-- buffer-local value into the global option, corrupting it for every later buffer
-- (measured: global fo became croqlj). That is why the deferral exists.
-- Second, the file is skipped when an explicit file argument was given: init.vim
-- opened _machine_specific.vim unconditionally, so `nvim some/file` listed both the
-- argument and the generated file (measured on master and on 9883691). Skipping it
-- there is intentional. Headless `--headless` never fires VimEnter, so a scripted
-- run sees no extra buffer.
if machine_just_created then
  vim.api.nvim_create_autocmd('VimEnter', {
    once = true,
    callback = function()
      if vim.fn.argc() == 0 and vim.api.nvim_buf_get_name(0) == '' then
        vim.cmd('edit ' .. vim.fn.fnameescape(machine))
      end
    end,
  })
end
