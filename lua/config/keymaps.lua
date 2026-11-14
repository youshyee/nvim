-- Core key mappings.
local map = vim.keymap.set
local cmd = function(mode, lhs, command, opts)
  opts = opts or {}
  map(mode, lhs, '<Cmd>' .. command .. '<CR>', opts)
end

-- Preserve familiar Normal-mode Vim behavior. Custom actions live in the
-- leader tree or use explicit visual-mode mappings instead of redefining
-- keys such as `J`, `K`, `S`, and `<C-r>`.
cmd('n', '<C-s>', 'write', { silent = true, desc = 'Write buffer' })
cmd('n', '<C-q>', 'q', { silent = true, desc = 'Quit window' })
map('x', '<', '<gv', { desc = 'Unindent and keep selection' })
map('x', '>', '>gv', { desc = 'Indent and keep selection' })
-- master's `noremap <bar> :join!<CR>` covers Normal, Visual, Select and
-- Operator-pending. `v` is visual+select in nvim; spelling out `x` and `s`
-- separately does NOT reproduce Select mode (measured: an `s`-only map inserts the
-- rhs literally into the selection and drops to Insert, while a `v` map executes it
-- like master does).
map({ 'n', 'o', 'v' }, '<Bar>', ':join!<CR>', { desc = 'Join lines' })

map('x', 'K', ":move '<-2<CR>gv-gv", { desc = 'Move selection up' })
map('x', 'J', ":move '>+1<CR>gv-gv", { desc = 'Move selection down' })

-- Ctrl-h remains Backspace in insert mode. Window navigation belongs in
-- normal/terminal mode; this also keeps Coc's snippet fallback reliable.
for _, direction in ipairs({ 'h', 'j', 'k', 'l' }) do
  map('n', '<C-' .. direction .. '>', '<C-w>' .. direction, { desc = 'Go to ' .. direction .. ' window' })
  map('t', '<C-' .. direction .. '>', '<C-\\><C-n><C-w>' .. direction, { desc = 'Go to ' .. direction .. ' window' })
end
map('t', '<C-n>', '<C-\\><C-n>', { desc = 'Leave terminal mode' })

-- master:init.vim had `inoremap <expr> <c-j> "\<C-n>"` / `<c-k> "\<C-p>"`; the Lua
-- migration dropped them, so Insert-mode completion navigation only worked when a
-- plugin happened to install a map. A literal key needs no `expr`.
--
-- These must be *recursive* (remap), not noremap: coc's popup handlers are global
-- expr maps (`inoremap <silent><expr> <C-n> coc#pum#visible() ? coc#pum#next(1) : "\<C-n>"`),
-- so a non-recursive rhs would skip them and fall back to builtin keyword completion,
-- leaving coc's popup unmovable. Measured: with such a global <C-n> handler, remap
-- reaches it and noremap does not. UltiSnips' `<buffer><nowait>` snippet-jump maps still
-- win while a snippet is active, because a buffer-local map outranks a global one.
map('i', '<C-j>', '<C-n>', { remap = true, desc = 'Next completion item' })
map('i', '<C-k>', '<C-p>', { remap = true, desc = 'Previous completion item' })

map({ 'n', 'x' }, '`', '~', { desc = 'Toggle case' })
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
  map('n', '<M-' .. (i == 10 and 0 or i) .. '>', i .. 'gt', { desc = 'Go to tab ' .. i })
end
map('n', 'n', 'nzzzv', { desc = 'Next search result' })
map('n', 'N', 'Nzzzv', { desc = 'Previous search result' })

-- Use display-aware vertical movement for wrapped text. Completion and
-- UltiSnips retain their documented insert-mode keys without overlap.
map('n', 'j', 'gj', { desc = 'Display-aware down movement' })
map('n', 'k', 'gk', { desc = 'Display-aware up movement' })
