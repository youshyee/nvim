-- Setup for Lua-native plugins and remaining legacy plugin globals.
local g = vim.g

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
    -- A failing setup used to be swallowed by a bare pcall: an invalid key left
    -- gpt unconfigured with no hint at all. Report it once instead.
    local ok_setup, err = pcall(gpt.setup, { api_key = api_key })
    if not ok_setup then
      vim.notify('gpt.nvim setup failed: ' .. tostring(err), vim.log.levels.WARN)
    end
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
  -- `dir` is not a directory scan: s:show_dir() -> s:display_by_path() ->
  -- s:filter_oldfiles() keeps only the MRU entries (v:oldfiles) under cwd, capped
  -- by g:startify_files_number. The header therefore must not claim "current
  -- directory contents", and it must not interpolate getcwd() either: it is
  -- evaluated once at config-load time, while startify renders with a getcwd()
  -- that vim-rooter changes on every buffer switch (stale-label bug).
  { type = 'dir', header = { '   Recent in this directory' } },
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
