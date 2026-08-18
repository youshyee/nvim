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

local function python_executable()
  local custom = vim.fn.exepath('pythonnvim')
  if custom ~= '' then return custom end
  local configured = vim.g.python3_host_prog
  if type(configured) == 'string' and configured ~= '' then return configured end
  local python3 = vim.fn.exepath('python3')
  return python3 ~= '' and python3 or 'python3'
end

local function terminal(command)
  vim.cmd('split')
  vim.cmd('terminal ' .. command)
end

function CompileRunGcc()
  local file = current_file()
  if file == '' or vim.bo.buftype ~= '' then
    vim.notify('RunFile needs a named file buffer', vim.log.levels.WARN)
    return
  end
  vim.cmd('write')
  local filetype = vim.bo.filetype
  local stem = current_stem()
  if filetype == 'c' then
    vim.cmd('silent !g++ ' .. shellescape(file) .. ' -o ' .. shellescape(stem))
    -- Execute the artifact we just built, not a cwd-relative basename.
    vim.cmd('!time ' .. shellescape(stem))
  elseif filetype == 'cpp' then
    vim.opt.splitbelow = true
    vim.cmd('!g++ -std=c++11 ' .. shellescape(file) .. ' -Wall -o ' .. shellescape(stem))
    vim.cmd('split')
    vim.cmd('resize -15')
    vim.cmd('terminal ' .. shellescape(stem))
  elseif filetype == 'java' then
    vim.cmd('!javac ' .. shellescape(file))
    vim.cmd('!time java ' .. shellescape(vim.fn.expand('%:t:r')))
  elseif filetype == 'sh' then
    vim.cmd('!time bash ' .. shellescape(file))
  elseif filetype == 'python' then
    vim.opt.splitbelow = true
    terminal(shellescape(python_executable()) .. ' ' .. shellescape(file))
  elseif filetype == 'html' then
    vim.cmd('silent !' .. (vim.g.mkdp_browser or '') .. ' ' .. shellescape(file) .. ' &')
  elseif filetype == 'markdown' then
    if vim.fn.exists(':MarkdownPreview') == 2 then
      vim.cmd('MarkdownPreview')
    else
      vim.notify('MarkdownPreview is unavailable; open a Markdown buffer or run :PlugInstall', vim.log.levels.WARN)
    end
  elseif filetype == 'tex' then
    vim.cmd('silent! VimtexStop')
    vim.cmd('silent! VimtexCompile')
  elseif filetype == 'javascript' then
    vim.opt.splitbelow = true
    terminal('export DEBUG="INFO,ERROR,WARNING"; node --trace-warnings .')
  elseif filetype == 'go' then
    vim.opt.splitbelow = true
    terminal('go run .')
  else
    vim.notify('No RunFile action configured for filetype: ' .. (filetype ~= '' and filetype or 'none'), vim.log.levels.INFO)
  end
end

-- VimL wrapper so :call CompileRunGcc() and exists('*CompileRunGcc') keep working.
vim.cmd([[
function! CompileRunGcc()
  lua CompileRunGcc()
endfunction
]])
vim.api.nvim_create_user_command('RunFile', function() CompileRunGcc() end, {
  desc = 'Compile or run the current file',
})
