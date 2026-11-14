-- Core key mappings. Every mapping below reproduces master:key.vim (and the
-- init.vim/functions.vim overrides applied after it), because the owner's
-- shortcuts are a contract. Config-authored keys that master remapped are
-- never silently replaced by the stock Vim/Neovim binding.
local map = vim.keymap.set
local cmd = function(mode, lhs, command, opts)
  opts = opts or {}
  map(mode, lhs, '<Cmd>' .. command .. '<CR>', opts)
end
-- `noremap` covers Normal, Visual, Select and Operator-pending. Neovim spells
-- that `n`, `v`, `o`: `v` is the visual+select kind (an `x`-only map would leave
-- Select mode unmapped, and an `s`-only map does not reproduce a `noremap`).
local ALL = { 'n', 'v', 'o' }

map(ALL, ';', ':')
map(ALL, 'Q', ':q<CR>', { desc = 'Quit window' })
map(ALL, 'S', ':w<CR>', { desc = 'Write buffer' })
map('n', '<C-s>', ':w<CR>', { silent = true, desc = 'Write buffer' })
map('n', '<C-q>', ':q<CR>', { silent = true, desc = 'Quit window' })
map('v', '<', '<gv', { desc = 'Unindent and keep selection' })
map('v', '>', '>gv', { desc = 'Indent and keep selection' })
map(ALL, '<Bar>', ':join!<CR>', { desc = 'Join lines' })

map('x', 'K', ":move '<-2<CR>gv-gv", { desc = 'Move selection up' })
map('x', 'J', ":move '>+1<CR>gv-gv", { desc = 'Move selection down' })
map('n', 'K', '5k', { desc = 'Move 5 lines up' })
map('n', 'J', '5j', { desc = 'Move 5 lines down' })
map(ALL, 'H', '0', { silent = true, desc = 'Start of line' })
map(ALL, 'L', '$', { silent = true, desc = 'End of line' })
map(ALL, 'W', '5w', { desc = 'Move 5 words forward' })
map(ALL, 'B', '5b', { desc = 'Move 5 words back' })
map(ALL, 'U', ':redo<CR>', { desc = 'Redo' })

-- Window navigation. master:key.vim mapped Insert-mode <C-h/j/k/l> as well
-- (init.vim then overrode <C-j>/<C-k> with completion navigation). A plugin's
-- buffer-local map (auto-pairs' <C-h> delete, UltiSnips' <C-l> expand) still
-- outranks these globals, exactly as on master.
for _, direction in ipairs({ 'h', 'j', 'k', 'l' }) do
  map('n', '<C-' .. direction .. '>', '<C-w>' .. direction, { desc = 'Go to ' .. direction .. ' window' })
  map('t', '<C-' .. direction .. '>', '<C-\\><C-n><C-w>' .. direction, { desc = 'Go to ' .. direction .. ' window' })
end
map('i', '<C-h>', '<C-\\><C-n><C-w>h', { desc = 'Leave insert, go to h window' })
map('i', '<C-l>', '<C-\\><C-n><C-w>l', { desc = 'Leave insert, go to l window' })
map('t', '<C-n>', '<C-\\><C-n>', { desc = 'Leave terminal mode' })

-- master:init.vim had `inoremap <expr> <c-j> "\<C-n>"` / `<c-k> "\<C-p>"`; the
-- Lua migration dropped them, so Insert-mode completion navigation only worked when a
-- plugin happened to install a map. Restored as recursive aliases: coc's popup
-- handlers are global expr maps (`inoremap <silent><expr> <C-n> …`), so a
-- non-recursive rhs would skip them and fall back to builtin completion.
-- UltiSnips' `<buffer><nowait>` snippet-jump maps still win while a snippet is
-- active, because a buffer-local map outranks a global one.
map('i', '<C-j>', '<C-n>', { remap = true, desc = 'Next completion item' })
map('i', '<C-k>', '<C-p>', { remap = true, desc = 'Previous completion item' })

map(ALL, '`', '~', { desc = 'Toggle case' })
-- Placeholder helpers (unchanged from the original config): `zz` jumps to the
-- next `<++>` marker and deletes it, `,.` in Normal mode inserts one, and the
-- insert-mode abbreviation below does the same from Insert mode.
map('n', 'zz', '<Esc>/<++><CR>:nohlsearch<CR>c4l', { desc = 'Insert placeholder' })
map('n', ',.', '<Esc>a<++><Esc>', { desc = 'Insert placeholder' })
vim.cmd('iabbrev ,. <++>')
cmd('n', 'zx', 'nohlsearch', { desc = 'Clear search highlight' })

cmd('n', '<M-j>', 'resize +2', { silent = true, desc = 'Increase window height' })
cmd('n', '<M-k>', 'resize -2', { silent = true, desc = 'Decrease window height' })
cmd('n', '<M-h>', 'vertical resize -2', { silent = true, desc = 'Decrease window width' })
cmd('n', '<M-l>', 'vertical resize +2', { silent = true, desc = 'Increase window width' })
cmd('n', '<Tab>', 'bnext', { silent = true, desc = 'Next buffer' })
cmd('n', '<S-Tab>', 'bprevious', { silent = true, desc = 'Previous buffer' })
for i = 1, 10 do
  map(ALL, '<M-' .. (i == 10 and 0 or i) .. '>', i .. 'gt', { desc = 'Go to tab ' .. i })
end
map(ALL, 'n', 'nzzzv', { desc = 'Next search result' })
map(ALL, 'N', 'Nzzzv', { desc = 'Previous search result' })

-- master:functions.vim: noremap <C-R> :call CompileRunGcc()<CR>
map(ALL, '<C-r>', ':call CompileRunGcc()<CR>', { desc = 'Compile/run current file' })

-- Use display-aware vertical movement for wrapped text. Completion and
-- UltiSnips retain their documented insert-mode keys without overlap.
map('n', 'j', 'gj', { desc = 'Display-aware down movement' })
map('n', 'k', 'gk', { desc = 'Display-aware up movement' })
