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
  vim.opt.splitbelow = true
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
  local dir = vim.fn.expand('%:p:h')
  if filetype == 'c' then
    terminal(string.format('gcc -Wall %s -o %s && %s', shellescape(file), shellescape(stem), shellescape(stem)))
  elseif filetype == 'cpp' then
    terminal(string.format('g++ -std=c++17 -Wall %s -o %s && %s', shellescape(file), shellescape(stem), shellescape(stem)))
  elseif filetype == 'java' then
    terminal(string.format('javac %s && java -cp %s %s', shellescape(file), shellescape(dir), shellescape(vim.fn.expand('%:t:r'))))
  elseif filetype == 'sh' or filetype == 'bash' or filetype == 'zsh' then
    terminal('bash ' .. shellescape(file))
  elseif filetype == 'python' then
    terminal(shellescape(python_executable()) .. ' ' .. shellescape(file))
  elseif filetype == 'html' then
    local browser = vim.g.mkdp_browser or ''
    if browser == '' or vim.fn.executable(browser) ~= 1 then
      browser = vim.fn.executable('xdg-open') == 1 and 'xdg-open' or ''
    end
    if browser == '' then
      vim.notify('No browser executable configured for HTML preview', vim.log.levels.WARN)
      return
    end
    vim.fn.jobstart({ browser, file }, { detach = true })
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
    if vim.fn.filereadable(vim.fn.getcwd() .. '/package.json') == 1 then
      terminal('export DEBUG="INFO,ERROR,WARNING"; node --trace-warnings .')
    else
      terminal('export DEBUG="INFO,ERROR,WARNING"; node --trace-warnings ' .. shellescape(file))
    end
  elseif filetype == 'go' then
    if vim.fn.filereadable(vim.fn.getcwd() .. '/go.mod') == 1 then
      terminal('go run .')
    else
      terminal('go run ' .. shellescape(file))
    end
  elseif filetype == 'lua' then
    terminal('nvim -l ' .. shellescape(file))
  elseif filetype == 'rust' then
    if vim.fn.filereadable(vim.fn.getcwd() .. '/Cargo.toml') == 1 then
      terminal('cargo run')
    else
      terminal(string.format('rustc %s -o %s && %s', shellescape(file), shellescape(stem), shellescape(stem)))
    end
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
