-- Neovim configuration (Lua migration of the original Vimscript setup).
-- Keep startup deterministic: no network installation is attempted automatically.
local config = vim.fn.stdpath('config')

-- Machine-specific settings are intentionally loaded before plugin startup.
local machine = config .. '/_machine_specific.lua'
local machine_default = config .. '/default_configs/_machine_specific_default.lua'
if vim.fn.filereadable(machine) == 0 and vim.fn.filereadable(machine_default) == 1 then
  vim.fn.writefile(vim.fn.readfile(machine_default), machine)
end
if vim.fn.filereadable(machine) == 1 then
  dofile(machine)
end

vim.g.maplocalleader = '\\'

require('config.options')
require('config.keymaps')
require('config.snippets')
require('config.functions')

vim.api.nvim_create_autocmd({ 'BufRead', 'BufNewFile' }, {
  pattern = '*.md',
  callback = function(args)
    vim.wo.spell = true
  end,
})
vim.api.nvim_create_autocmd('BufEnter', {
  callback = function(args)
    local dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(args.buf), ':p:h')
    if dir ~= '' then pcall(vim.cmd, 'silent! lcd ' .. vim.fn.fnameescape(dir)) end
  end,
})

require('config.plugins')
-- Coc restores comment formatting flag during startup in the Vimscript baseline.
vim.opt.formatoptions:append('c')

vim.cmd('colorscheme gruvbox')
vim.api.nvim_set_hl(0, 'NonText', { ctermfg = 'gray', fg = 'grey10' })
vim.cmd('nohlsearch')
