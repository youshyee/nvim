-- Setup for Lua-native plugins and remaining legacy plugin globals.
local g = vim.g

vim.api.nvim_create_user_command('ConfigHealth', function()
  local ime_bin = vim.fn.executable('fcitx5-remote') == 1 and 'fcitx5-remote' or 'fcitx-remote'
  local items = {
    { 'rg', 'ripgrep' }, { 'fzf', 'fzf' }, { 'git', 'Git' },
    { vim.g.python3_host_prog or 'python3', 'Python 3' },
    { 'node', 'Node.js' }, { 'lazygit', 'lazygit' }, { 'ranger', 'ranger' },
    { 'clangd', 'clangd' }, { 'xclip', 'xclip' }, { ime_bin, 'IME remote' },
    { 'ctags', 'ctags (optional)' },
  }
  local lines = { 'Neovim configuration environment', 'cwd: ' .. vim.fn.getcwd() }
  for _, item in ipairs(items) do
    local executable, label = item[1], item[2]
    lines[#lines + 1] = string.format('%s: %s', label, vim.fn.executable(executable) == 1 and 'available' or 'missing')
  end
  vim.notify(table.concat(lines, '\n'), vim.log.levels.INFO)
end, { desc = 'Show configuration dependency status' })

-- Lazy-load gpt.nvim on first key press instead of requiring it at startup.
local gpt_configured = false
local function call_gpt(name)
  local ok_mod, gpt = pcall(require, 'gpt')
  if not ok_mod then
    vim.notify('gpt.nvim is unavailable: ' .. tostring(gpt), vim.log.levels.WARN)
    return
  end
  if not gpt_configured then
    local api_key = vim.env.ARK_API_KEY
    if type(api_key) ~= 'string' or api_key == '' then
      vim.notify('gpt.nvim requires ARK_API_KEY in the environment', vim.log.levels.WARN)
      return
    end
    local ok_setup, err = pcall(gpt.setup, { api_key = api_key })
    if not ok_setup then
      vim.notify('gpt.nvim setup failed: ' .. tostring(err), vim.log.levels.WARN)
      return
    end
    gpt_configured = true
  end
  if type(gpt[name]) == 'function' then
    gpt[name]()
  else
    vim.notify('gpt.nvim function missing: ' .. tostring(name), vim.log.levels.WARN)
  end
end

local function gmap(mode, lhs, name, opts)
  vim.keymap.set(mode, lhs, function() call_gpt(name) end, opts)
end
local visual = { silent = false, noremap = true }
gmap('v', '<C-g>p', 'visual_prompt', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt' }))
gmap('v', '<C-g>P', 'visual_promptdsr1', vim.tbl_extend('force', visual, { desc = '[G]pt [P]rompt R1' }))
gmap('v', '<C-g>r', 'visual_optimize', { silent = true, noremap = true, desc = '[G]pt [R]ewrite' })
gmap('v', '<C-g>c', 'visual_code', vim.tbl_extend('force', visual, { desc = '[G]pt [C]ode optimize' }))
gmap('v', '<C-g>C', 'visual_coder1', vim.tbl_extend('force', visual, { desc = '[G]pt [C]ode R1' }))
gmap('v', '<C-g>t', 'visual_translate', vim.tbl_extend('force', visual, { desc = '[G]pt [T]ranslate' }))
gmap('v', '<C-g>m', 'visual_promptengineer', vim.tbl_extend('force', visual, { desc = '[G]pt [M]ake prompt' }))
gmap('v', '<C-g>w', 'visual_rewrite', vim.tbl_extend('force', visual, { desc = '[G]pt [W]rite academic' }))
gmap('v', '<C-g>g', 'visual_grammarcheck', vim.tbl_extend('force', visual, { desc = '[G]pt [G]rammar check' }))
for _, mode in ipairs({ 'n', 'i' }) do
  gmap(mode, '<C-g>p', 'promptds3', { silent = true, noremap = true, desc = '[G]pt [P]rompt DS3' })
  gmap(mode, '<C-g>P', 'promptdsr1', { silent = true, noremap = true, desc = '[G]pt [P]rompt R1' })
end

-- Startify settings.
local config_dir = vim.fn.stdpath('config')
local session_dir = vim.fn.stdpath('state') .. '/sessions'
pcall(vim.fn.mkdir, session_dir, 'p')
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
