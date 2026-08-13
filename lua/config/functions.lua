-- User functions.
local function shellescape(value)
  return vim.fn.shellescape(value)
end

local function current_file()
  return vim.fn.expand('%:p')
end

local function current_stem()
  return vim.fn.expand('%:r')
end

local function terminal(command)
  vim.cmd('split')
  vim.cmd('terminal ' .. command)
end

function CompileRunGcc()
  vim.cmd('write')
  local filetype = vim.bo.filetype
  local file = current_file()
  local stem = current_stem()
  if filetype == 'c' then
    vim.cmd('silent !g++ ' .. shellescape(file) .. ' -o ' .. shellescape(stem))
    vim.cmd('!time ' .. shellescape('./' .. vim.fn.fnamemodify(stem, ':t')))
  elseif filetype == 'cpp' then
    vim.opt.splitbelow = true
    vim.cmd('!g++ -std=c++11 ' .. shellescape(file) .. ' -Wall -o ' .. shellescape(stem))
    vim.cmd('split')
    vim.cmd('resize -15')
    vim.cmd('terminal ' .. shellescape('./' .. vim.fn.fnamemodify(stem, ':t')))
  elseif filetype == 'java' then
    vim.cmd('!javac ' .. shellescape(file))
    vim.cmd('!time java ' .. shellescape(vim.fn.expand('%:t:r')))
  elseif filetype == 'sh' then
    vim.cmd('!time bash ' .. shellescape(file))
  elseif filetype == 'python' then
    vim.opt.splitbelow = true
    terminal('$HOME/.local/bin/pythonnvim ' .. shellescape(file))
  elseif filetype == 'html' then
    vim.cmd('silent !' .. (vim.g.mkdp_browser or '') .. ' ' .. shellescape(file) .. ' &')
  elseif filetype == 'markdown' then
    vim.cmd('InstantMarkdownPreview')
  elseif filetype == 'tex' then
    vim.cmd('silent! VimtexStop')
    vim.cmd('silent! VimtexCompile')
  elseif filetype == 'javascript' then
    vim.opt.splitbelow = true
    terminal('export DEBUG="INFO,ERROR,WARNING"; node --trace-warnings .')
  elseif filetype == 'go' then
    vim.opt.splitbelow = true
    terminal('go run .')
  end
end

vim.keymap.set({ 'n', 'v', 'o' }, '<C-r>', ':call CompileRunGcc()<CR>')

-- VimL wrapper so :call CompileRunGcc() and exists('*CompileRunGcc') keep working.
vim.cmd([[
function! CompileRunGcc()
  lua CompileRunGcc()
endfunction
]])
