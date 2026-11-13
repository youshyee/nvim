-- Setup for Lua-native plugins and remaining legacy plugin globals.
local g = vim.g
local function dependency_warning(command, feature)
  if vim.fn.exists(':' .. command) ~= 2 then
    vim.notify(feature .. ' is unavailable. Run :PlugInstall and check its external dependency.', vim.log.levels.WARN)
    return false
  end
  return true
end

vim.api.nvim_create_user_command('ConfigHealth', function()
  local items = {
    { 'rg', 'ripgrep' }, { 'fzf', 'fzf' }, { 'git', 'Git' },
    { vim.g.python3_host_prog or 'python3', 'Python 3' },
  }
  local lines = { 'Neovim configuration environment', 'cwd: ' .. vim.fn.getcwd() }
  for _, item in ipairs(items) do
    local executable, label = item[1], item[2]
    lines[#lines + 1] = string.format('%s: %s', label, vim.fn.executable(executable) == 1 and 'available' or 'missing')
  end
  vim.notify(table.concat(lines, '\n'), vim.log.levels.INFO)
end, { desc = 'Show configuration dependency status' })

local gpt_ok, gpt = pcall(require, 'gpt')
if gpt_ok then
  -- gpt.nvim prints a nag on setup when api_key is nil, which would land in
  -- stdout and :messages on every start. Configuring is only meaningful with a
  -- real key; without one the plugin simply stays unconfigured and silent.
  local api_key = vim.env.ARK_API_KEY
  if type(api_key) == 'string' and api_key ~= '' then
    pcall(gpt.setup, { api_key = api_key })
  end
  local function gmap(mode, lhs, name, opts)
    if type(gpt[name]) == 'function' then vim.keymap.set(mode, lhs, gpt[name], opts) end
  end
  local visual = { silent = false, noremap = true }
  gmap('v', '<C-g>p', 'visual_prompt', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
  gmap('v', '<C-g>P', 'visual_promptdsr1', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
  gmap('v', '<C-g>r', 'visual_optimize', { silent = true, noremap = true, desc = '[G]pt [R]ewrite' })
  gmap('v', '<C-g>c', 'visual_code', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
  gmap('v', '<C-g>C', 'visual_coder1', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
  gmap('v', '<C-g>t', 'visual_translate', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
  gmap('v', '<C-g>m', 'visual_promptengineer', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
  gmap('v', '<C-g>w', 'visual_rewrite', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
  gmap('v', '<C-g>g', 'visual_grammarcheck', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
  for _, mode in ipairs({ 'n', 'i' }) do
    gmap(mode, '<C-g>p', 'promptds3', { silent = true, noremap = true, desc = '[G]pt [P]rompt' })
    gmap(mode, '<C-g>P', 'promptdsr1', { silent = true, noremap = true, desc = '[G]pt [P]rompt' })
  end
end

-- Startify settings.
local config_dir = vim.fn.stdpath('config')
local session_dir = vim.fn.stdpath('state') .. '/sessions'
vim.fn.mkdir(session_dir, 'p')
g.startify_custom_header = {
  '    __        __   _                            ____  _      _                   _',
  '    \\ \\      / /__| | ___ ___  _ __ ___   ___  |  _ \\(_) ___| |__   __ _ _ __ __| |',
  '     \\ \\ /\\ / / _ \\ |/ __/ _ \\| |_ ` _ \\ / _ \\ | |_) | |/ __| |_ \\ / _` | |__/ _` |',
  '      \\ V  V /  __/ | (_| (_) | | | | | |  __/ |  _ <| | (__| | | | (_| | | | (_| |',
  '       \\_/\\_/ \\___|_|\\___\\___/|_| |_| |_|\\___| |_| \\_\\_\\___|_| |_|\\__,_|_|  \\__,_|',
}
g.startify_session_dir = session_dir
g.startify_lists = {
  { type = 'files', header = { '   Files' } },
  { type = 'dir', header = { '   Current Directory ' .. vim.fn.getcwd() } },
  { type = 'sessions', header = { '   Sessions' } },
  { type = 'bookmarks', header = { '   Bookmarks' } },
}
g.startify_session_autoload = 1
g.startify_session_delete_buffers = 1
g.startify_change_to_vcs_root = 1
g.startify_fortune_use_unicode = 1
g.startify_session_persistence = 1
g.webdevicons_enable_startify = 1
g.startify_bookmarks = {
  { i = vim.fn.expand('~/.config/i3/config') },
  { v = config_dir .. '/init.lua' },
  { z = vim.fn.expand('~/.config/zsh/zshrc') },
}
g.startify_enable_special = 0
-- The plugin checks exists('*StartifyEntryFormat'), so a VimL function is required.
vim.cmd([[
function! StartifyEntryFormat()
  return 'WebDevIconsGetFileTypeSymbol(absolute_path) ." ". entry_path'
endfunction
]])

-- AsyncTasks picker from the original script-local implementation.
local function async_task_fzf()
  -- asynctasks.vim is deferred (`on = 'AsyncTask'`), so its autoload function
  -- is missing until the plugin is loaded; load it explicitly before calling.
  if vim.fn.exists('*asynctasks#source') == 0 then
    pcall(vim.fn['plug#load'], 'asynctasks.vim')
  end
  if vim.fn.exists('*asynctasks#source') == 0 then
    vim.notify('AsyncTask picker needs asynctasks.vim; run :PlugInstall', vim.log.levels.WARN)
    return
  end
  local rows = vim.fn['asynctasks#source'](vim.o.columns * 48 / 100)
  local source = {}
  for _, row in ipairs(rows) do source[#source + 1] = row[1] .. '  ' .. row[2] .. '  : ' .. row[3] end
  local function sink(what)
    local name = what:match('^%s*(.-)%s*<')
    if name and name ~= '' then vim.cmd('AsyncTask ' .. vim.fn.fnameescape(name)) end
  end
  local opts = { source = source, sink = sink, options = '+m --nth 1 --inline-info --tac' }
  for key, value in pairs(g.fzf_layout) do
    opts[key] = value
  end
  vim.fn['fzf#run'](opts)
end
vim.api.nvim_create_user_command('AsyncTaskFzf', async_task_fzf, {})
