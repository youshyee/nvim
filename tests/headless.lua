-- Deterministic smoke tests for the Lua configuration.
local o = vim.o
assert(o.number and o.relativenumber and o.termguicolors and o.hidden)
assert(not o.autochdir and o.signcolumn == 'yes')
assert(o.list and o.wrap and o.splitbelow and o.splitright and o.cursorline)
assert(vim.opt_global.tabstop:get() == 2 and vim.opt_global.shiftwidth:get() == 2 and not vim.opt_global.expandtab:get())
-- `nvim -l` intentionally lowers updatetime for scripts; interactive startup uses 300.
assert(o.foldmethod == 'indent' and o.foldlevel == 99 and (o.updatetime == 1 or o.updatetime == 300))
local fo = vim.opt_global.formatoptions:get()
assert(vim.opt_global.timeout:get() and vim.opt_global.timeoutlen:get() == 500)
assert(vim.opt_global.ttimeout:get() and vim.opt_global.ttimeoutlen:get() == 50)
assert(fo.t and fo.c and fo.q and fo.j and not fo.r and not fo.o)
assert(vim.g.mapleader == ' ' and vim.g.maplocalleader == '\\')
assert(type(vim.g.mkdp_browser) == 'string' and vim.g.mkdp_browser ~= '')
assert(#vim.tbl_keys(vim.g.plugs) == 61)
for _, name in ipairs({ 'fzf', 'coc.nvim', 'vimspector', 'markdown-preview.nvim', 'vim-visual-multi' }) do
  assert(vim.g.plugs[name] and vim.fn.isdirectory(vim.g.plugs[name].dir) == 1, name .. ' plugin missing')
end
assert(vim.fn.type(vim.g.plugs.fzf['do']) == 2)
assert(vim.fn.type(vim.g.plugs['markdown-preview.nvim']['do']) == 2)
assert(vim.g.plugs['coc.nvim'].branch == 'release' and vim.g.plugs['vim-visual-multi'].branch == 'master')
assert(vim.fn.exists(':Files') == 2 and vim.fn.exists(':Rg') == 2 and vim.fn.exists(':RG') == 2)
assert(vim.fn.exists(':GGrep') == 2 and vim.fn.exists(':Format') == 2 and vim.fn.exists(':Fold') == 2)
assert(vim.fn.exists(':OR') == 2 and vim.fn.exists(':AsyncTaskFzf') == 2 and vim.fn.exists(':RunFile') == 2 and vim.fn.exists(':ConfigHealth') == 2)
local function rhs(mode, lhs)
  return vim.fn.maparg(lhs, mode, false, true).rhs
end
assert(rhs('n', ';') == nil)
assert(rhs('n', 'j') == 'gj' and rhs('n', 'k') == 'gk')
assert(rhs('n', 'K') == nil and rhs('n', 'J') == nil)
assert(rhs('n', 'S') == nil and rhs('n', '<C-r>') == nil)
assert(rhs('n', '<C-s>') ~= '' and rhs('n', '<C-q>') ~= '')
assert(rhs('i', '<C-j>') == nil and rhs('i', '<C-k>') == nil, 'UltiSnips owns snippet jump keys')
assert(rhs('t', '<C-h>') ~= '' and rhs('t', '<C-l>') ~= '')
assert(vim.fn.maparg('<C-g>p', 'n', false, true).callback ~= nil)
assert(vim.g.copilot_enabled == false and vim.g.copilot_no_tab_map == true)
assert(vim.fn.maparg('<Tab>', 'i', false, true).rhs == 'v:lua.CocTab()', 'Coc owns insert Tab')

local path = vim.api.nvim_buf_get_name(0)
vim.bo.filetype = 'markdown'
vim.api.nvim_exec_autocmds('FileType', { buffer = 0 })
assert(vim.wo.spell, 'markdown buffers should enable spell')
vim.bo.filetype = 'tex'
vim.api.nvim_exec_autocmds('FileType', { buffer = 0 })
assert(vim.wo.spell, 'LaTeX buffers should enable spell')
vim.bo.filetype = 'markdown'
vim.api.nvim_exec_autocmds('FileType', { buffer = 0 })
vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'trailing whitespace   ' })
vim.cmd('write! ' .. vim.fn.fnameescape(path))
assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == 'trailing whitespace   ', 'Markdown hard breaks must be preserved')
vim.bo.filetype = 'text'
vim.cmd('write! ' .. vim.fn.fnameescape(path))
assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == 'trailing whitespace', 'text trailing whitespace should be trimmed')
vim.fn.delete(path)

-- Regression tests from the Lua-vs-Vimscript audit.
assert(vim.fn.exists('*CompileRunGcc') == 1, 'CompileRunGcc VimL wrapper')
assert(vim.fn.exists(':XTabInfo') == 0, 'retired XTabline commands must not be advertised')
assert(vim.fn.exists('*Show_documentation') == 1, 'Show_documentation VimL wrapper')
assert(vim.fn.exists('*StartifyEntryFormat') == 1, 'StartifyEntryFormat VimL wrapper')
assert(vim.fn.exists('*which_key#register') == 1, 'which_key autoload registered')
assert(vim.fn.exists(':WhichKey') == 2, ':WhichKey command')
-- insert-mode C-n must be coc completion, not an escape mapping
local cn = vim.fn.maparg('<C-n>', 'i', false, true).rhs
assert(cn:match('coc#pum#visible') ~= nil, 'insert C-n should be coc completion')
-- Coc's whitespace fallback must refresh after a non-whitespace character.
vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'foo' })
vim.api.nvim_win_set_cursor(0, { 1, 4 })
assert(CocTab() == vim.fn['coc#refresh'](), 'CocTab should refresh after text')
-- mode coverage of noremap-style maps
assert(vim.fn.maparg('<M-1>', 'n', false, true).rhs == '1gt', 'M-1 normal')
assert(not vim.fn.maparg('<M-1>', 'v', false, true).rhs, 'M-1 visual remains unmapped')
assert(vim.fn.maparg('\\p', 'v', false, true).rhs ~= '', 'backslash-p visual')
assert(vim.fn.maparg('z/', 'o', false, true).rhs ~= '', 'z/ operator')
assert(vim.fn.maparg("'", 'o', false, true).rhs == '<Plug>(easymotion-bd-f)', 'easymotion operator')
assert(vim.fn.maparg('<Space>', 's', false, true).rhs ~= '', 'Space select mode')

-- visual range behavior (matches the original :move/:join!/:TComment mappings)
local function visual_behavior(keys, lines)
  local path = vim.fn.tempname() .. '.tmp'
  vim.fn.writefile(lines, path)
  vim.cmd('silent edit ' .. vim.fn.fnameescape(path))
  pcall(vim.cmd, 'silent! normal 3GVj' .. keys)
  local after = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  vim.fn.delete(path)
  return table.concat(after, '\n')
end
assert(visual_behavior('K', { '1', '2', '3', '4', '5' }) == '1\n3\n4\n2\n5', 'visual K moves block up')
assert(visual_behavior('J', { '1', '2', '3', '4', '5' }) == '1\n2\n5\n3\n4', 'visual J moves block down')
assert(visual_behavior('|', { '1', '2', '3', '4', '5' }) == '1\n2\n34\n5', 'visual | joins block')

print('Lua configuration smoke tests passed')
