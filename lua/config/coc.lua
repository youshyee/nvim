-- coc.nvim setup and mappings.
local g = vim.g
local map = vim.keymap.set
local plug = { remap = true, silent = true }

local function check_back_space()
  local col = vim.fn.col('.') - 1
  local line = vim.fn.getline('.')
  return col == 0 or line:sub(col, col):match('%s') ~= nil
end

-- Coc owns a custom completion popup, so use Coc's popup API rather than
-- Vim's builtin `pumvisible()`/`complete_info()` helpers.
-- Named Lua callbacks keep maparg().rhs available to legacy plugins such as auto-pairs.
_G.CocTab = function()
  if vim.fn['coc#pum#visible']() == 1 then return vim.fn['coc#pum#next'](1) end
  if check_back_space() then return vim.api.nvim_replace_termcodes('<Tab>', true, false, true) end
  return vim.fn['coc#refresh']()
end
_G.CocSTab = function()
  if vim.fn['coc#pum#visible']() == 1 then return vim.fn['coc#pum#prev'](1) end
  return vim.api.nvim_replace_termcodes('<BS>', true, false, true)
end
_G.CocRefresh = function() return vim.fn['coc#refresh']() end
_G.CocCR = function()
  if vim.fn['coc#pum#visible']() == 1 then return vim.fn['coc#pum#confirm']() end
  vim.fn['coc#on_enter']()
  return vim.api.nvim_replace_termcodes('<C-g>u<CR>', true, false, true)
end
map('i', '<Tab>', 'v:lua.CocTab()', { expr = true, silent = true })
map('i', '<S-Tab>', 'v:lua.CocSTab()', { expr = true })
map('i', '<C-Space>', 'v:lua.CocRefresh()', { expr = true, silent = true })
map('i', '<CR>', 'v:lua.CocCR()', { expr = true })

_G.Show_documentation = function()
  if vim.tbl_contains({ 'vim', 'help' }, vim.bo.filetype) then
    local word = vim.fn.expand('<cword>')
    local ok, err = pcall(vim.cmd, 'help ' .. word)
    if not ok then
      vim.notify('No help entry for ' .. word .. ': ' .. tostring(err), vim.log.levels.WARN)
    end
  else
    pcall(vim.fn['CocAction'], 'doHover')
  end
end

for lhs, rhs in pairs({
  gd = '<Plug>(coc-definition)', gy = '<Plug>(coc-type-definition)',
  gi = '<Plug>(coc-implementation)', gr = '<Plug>(coc-references)',
}) do map('n', lhs, rhs, plug) end
map('n', '<C-c>', '<Cmd>CocCommand<CR>')
map({ 'x', 'o' }, 'if', '<Plug>(coc-funcobj-i)', { remap = true })
map({ 'x', 'o' }, 'af', '<Plug>(coc-funcobj-a)', { remap = true })

vim.api.nvim_create_user_command('Format', function()
  local ok, err = pcall(vim.fn['CocAction'], 'format')
  if not ok then vim.notify('CoC Format failed: ' .. tostring(err), vim.log.levels.WARN) end
end, {})
vim.api.nvim_create_user_command('Fold', function(opts)
  local ok, err = pcall(vim.fn['CocAction'], 'fold', unpack(opts.fargs))
  if not ok then vim.notify('CoC Fold failed: ' .. tostring(err), vim.log.levels.WARN) end
end, { nargs = '?' })
vim.api.nvim_create_user_command('OR', function()
  local ok, err = pcall(vim.fn['CocAction'], 'runCommand', 'editor.action.organizeImport')
  if not ok then vim.notify('CoC OrganizeImport failed: ' .. tostring(err), vim.log.levels.WARN) end
end, {})
local coc_group = vim.api.nvim_create_augroup('youshyee_coc', { clear = true })
vim.api.nvim_create_autocmd('CursorHold', {
  group = coc_group,
  callback = function()
    if vim.bo.buftype ~= '' or vim.b.large_file then
      return
    end
    pcall(vim.fn['CocActionAsync'], 'highlight')
  end,
})
g.snips_author = 'Xinyu Yang'
-- The previous `vim.opt.statusline:prepend("%{coc#status()}…")` was dead code:
-- airline replaces 'statusline' wholesale with %!airline#statusline(1), and its
-- whitelisted `coc` extension already renders coc status/current function.

-- VimL wrapper so :call Show_documentation() and exists('*Show_documentation') keep working.
vim.cmd([[
function! Show_documentation()
  lua Show_documentation()
endfunction
]])
