-- Deterministic smoke tests for the Lua configuration.
local o = vim.o
assert(o.number and o.relativenumber and o.termguicolors and o.hidden)
assert(o.list and o.wrap and o.splitbelow and o.splitright and o.cursorline)
assert(vim.opt_global.tabstop:get() == 2 and vim.opt_global.shiftwidth:get() == 2 and not vim.opt_global.expandtab:get())
assert(o.foldmethod == 'indent' and o.foldlevel == 99 and o.updatetime == 1)
local fo = vim.opt_global.formatoptions:get()
assert(vim.opt_global.timeoutlen:get() == 500 and vim.opt_global.ttimeoutlen:get() == 0)
assert(fo.t and fo.c and fo.q and fo.j and not fo.r and not fo.o)
assert(vim.g.mapleader == ' ' and vim.g.maplocalleader == '\\')
assert(vim.g.mkdp_browser == '/home/youshyee/.local/bin/privatebrowser')
assert(#vim.tbl_keys(vim.g.plugs) == 65)
for _, name in ipairs({ 'fzf', 'coc.nvim', 'vimspector', 'markdown-preview.nvim', 'vim-visual-multi' }) do
  assert(vim.g.plugs[name] and vim.fn.isdirectory(vim.g.plugs[name].dir) == 1, name .. ' plugin missing')
end
assert(vim.fn.type(vim.g.plugs.fzf['do']) == 2)
assert(vim.fn.type(vim.g.plugs['markdown-preview.nvim']['do']) == 2)
assert(vim.g.plugs['coc.nvim'].branch == 'release' and vim.g.plugs['vim-visual-multi'].branch == 'master')
assert(vim.fn.exists(':Files') == 2 and vim.fn.exists(':Rg') == 2 and vim.fn.exists(':RG') == 2)
assert(vim.fn.exists(':GGrep') == 2 and vim.fn.exists(':Format') == 2 and vim.fn.exists(':Fold') == 2)
assert(vim.fn.exists(':OR') == 2 and vim.fn.exists(':AsyncTaskFzf') == 2)
local function rhs(mode, lhs)
  return vim.fn.maparg(lhs, mode, false, true).rhs
end
assert(rhs('n', ';') == ':')
assert(rhs('n', 'j') == 'gj' and rhs('n', 'k') == 'gk')
assert(rhs('n', 'K') == '5k' and rhs('n', 'J') == '5j')
assert(rhs('n', '<C-s>') ~= '' and rhs('n', '<C-q>') ~= '')
assert(rhs('t', '<C-h>') ~= '' and rhs('t', '<C-l>') ~= '')
assert(vim.fn.maparg('<C-g>p', 'n', false, true).callback ~= nil)

local path = vim.api.nvim_buf_get_name(0)
vim.bo.filetype = 'markdown'
vim.api.nvim_exec_autocmds('BufRead', { buffer = 0 })
assert(vim.wo.spell, 'markdown buffers should enable spell')
vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'trailing whitespace   ' })
vim.cmd('write! ' .. vim.fn.fnameescape(path))
assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == 'trailing whitespace')
vim.fn.delete(path)
print('Lua configuration smoke tests passed')
