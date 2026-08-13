-- Core key mappings.
local map = vim.keymap.set
local cmd = function(mode, lhs, command, opts)
  opts = opts or {}
  map(mode, lhs, '<Cmd>' .. command .. '<CR>', opts)
end
local noremap_modes = { 'n', 'v', 'o' }

map(noremap_modes, ';', ':')
cmd(noremap_modes, 'Q', 'q')
cmd(noremap_modes, 'S', 'w')
cmd('n', '<C-s>', 'w', { silent = true })
cmd('n', '<C-q>', 'q', { silent = true })
map({ 'x', 's' }, '<', '<gv')
map({ 'x', 's' }, '>', '>gv')
cmd(noremap_modes, '<Bar>', 'join!')

map('x', 'K', "<Cmd>move '<-2<CR>gv-gv")
map('x', 'J', "<Cmd>move '>+1<CR>gv-gv")
map('n', 'K', '5k')
map('n', 'J', '5j')
map(noremap_modes, 'H', '0', { silent = true })
map(noremap_modes, 'L', '$', { silent = true })
map(noremap_modes, 'W', '5w')
map(noremap_modes, 'B', '5b')
cmd(noremap_modes, 'U', 'redo')

for _, mode in ipairs({ 'i', 'n' }) do
  map(mode, '<C-h>', '<C-w>h')
  map(mode, '<C-j>', '<C-w>j')
  map(mode, '<C-k>', '<C-w>k')
  map(mode, '<C-l>', '<C-w>l')
end
for _, direction in pairs({ h = 'h', j = 'j', k = 'k', l = 'l' }) do
  map('t', '<C-' .. direction .. '>', '<C-\\><C-n><C-w>' .. direction)
end
map('i', '<C-n>', '<C-\\><C-n>')
map('t', '<C-n>', '<C-\\><C-n>')

map(noremap_modes, '`', '~')
map('n', 'zz', '<Esc>/<++><CR>:nohlsearch<CR>c4l')
map('n', ',.', '<Esc>a<++><Esc>')
vim.cmd('iabbrev ,. <++>')
map('n', 'zx', '<Cmd>nohlsearch<CR>')

cmd(noremap_modes, '<M-j>', 'resize +2', { silent = true })
cmd(noremap_modes, '<M-k>', 'resize -2', { silent = true })
cmd(noremap_modes, '<M-h>', 'vertical resize -2', { silent = true })
cmd(noremap_modes, '<M-l>', 'vertical resize +2', { silent = true })
cmd('n', '<Tab>', 'bnext', { silent = true })
cmd('n', '<S-Tab>', 'bprevious', { silent = true })
for i = 1, 10 do
  map('n', '<M-' .. (i == 10 and 0 or i) .. '>', i .. 'gt')
end
map(noremap_modes, 'n', 'nzzzv')
map(noremap_modes, 'N', 'Nzzzv')

-- The original init.vim used expression mappings for completion navigation.
map('i', '<C-j>', function()
  return vim.api.nvim_replace_termcodes('<C-n>', true, false, true)
end, { expr = true })
map('i', '<C-k>', function()
  return vim.api.nvim_replace_termcodes('<C-p>', true, false, true)
end, { expr = true })
map('n', 'j', 'gj')
map('n', 'k', 'gk')
