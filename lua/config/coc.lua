-- coc.nvim setup and mappings.
local g = vim.g
local map = vim.keymap.set
local plug = { remap = true, silent = true }

local function check_back_space()
  local col = vim.fn.col('.') - 1
  return col == 0 or vim.fn.getline('.')[col] ~= '\\s'
end

-- Named Lua callbacks keep maparg().rhs available to legacy plugins such as auto-pairs.
_G.CocTab = function()
  if vim.fn.pumvisible() == 1 then return vim.api.nvim_replace_termcodes('<C-n>', true, false, true) end
  if check_back_space() then return vim.api.nvim_replace_termcodes('<Tab>', true, false, true) end
  return vim.fn['coc#refresh']()
end
_G.CocSTab = function()
  if vim.fn.pumvisible() == 1 then return vim.api.nvim_replace_termcodes('<C-p>', true, false, true) end
  return vim.api.nvim_replace_termcodes('<C-h>', true, false, true)
end
_G.CocRefresh = function() return vim.fn['coc#refresh']() end
_G.CocCR = function()
  local info = vim.fn.complete_info({ 'selected' })
  if info.selected and info.selected ~= -1 then return vim.api.nvim_replace_termcodes('<C-y>', true, false, true) end
  return vim.api.nvim_replace_termcodes('<C-g>u<CR>', true, false, true)
end
map('i', '<Tab>', 'v:lua.CocTab()', { expr = true, silent = true })
map('i', '<S-Tab>', 'v:lua.CocSTab()', { expr = true })
map('i', '<C-Space>', 'v:lua.CocRefresh()', { expr = true, silent = true })
map('i', '<CR>', 'v:lua.CocCR()', { expr = true })

_G.Show_documentation = function()
  if vim.tbl_contains({ 'vim', 'help' }, vim.bo.filetype) then
    vim.cmd('help ' .. vim.fn.expand('<cword>'))
  else
    vim.fn['CocAction']('doHover')
  end
end

for lhs, rhs in pairs({
  gd = '<Plug>(coc-definition)', gy = '<Plug>(coc-type-definition)',
  gi = '<Plug>(coc-implementation)', gr = '<Plug>(coc-references)',
}) do map('n', lhs, rhs, plug) end
map('n', '<C-c>', '<Cmd>CocCommand<CR>')
map({ 'x', 'o' }, 'if', '<Plug>(coc-funcobj-i)', { remap = true })
map({ 'x', 'o' }, 'af', '<Plug>(coc-funcobj-a)', { remap = true })

vim.api.nvim_create_user_command('Format', function() vim.fn['CocAction']('format') end, {})
vim.api.nvim_create_user_command('Fold', function(opts) vim.fn['CocAction']('fold', unpack(opts.fargs)) end, { nargs = '?' })
vim.api.nvim_create_user_command('OR', function() vim.fn['CocAction']('runCommand', 'editor.action.organizeImport') end, {})
vim.api.nvim_create_autocmd('CursorHold', { callback = function() pcall(vim.fn['CocActionAsync'], 'highlight') end })
g.snips_author = 'Xinyu Yang'
vim.opt.statusline:prepend("%{coc#status()}%{get(b:,'coc_current_function','')}")

-- VimL wrapper so :call Show_documentation() and exists('*Show_documentation') keep working.
vim.cmd([[
function! Show_documentation()
  lua Show_documentation()
endfunction
]])
