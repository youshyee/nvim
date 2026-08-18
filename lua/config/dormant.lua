-- Settings from the original plugconfig files that were not sourced by plugins.vim.
-- This module is intentionally not required by init.lua, preserving their dormant state.
local M = {}
function M.setup()
  vim.api.nvim_set_hl(0, 'CodiVirtualText', { fg = '#98C379' })
  vim.g['codi#virtual_text_prefix'] = '❯ '
  vim.g['codi#aliases'] = { ['javascript.jsx'] = 'javascript' }
  local pythonvim = vim.fn.exepath('pythonvim')
  if pythonvim == '' then pythonvim = 'python3' end
  vim.g['codi#interpreters'] = { python = { bin = pythonvim, prompt = '^\\(>>>\\|\\.\\.\\.\\) ' } }
  vim.g.highlightedyank_highlight_duration = 500
  vim.g.instant_markdown_slow = 0
  vim.g.instant_markdown_autostart = 0
  vim.g.instant_markdown_autoscroll = 1
  vim.g.instant_markdown_browser = 'brave-browser --new-window'
  vim.cmd('cnoreabbrev sudowrite w suda://%')
  vim.cmd('cnoreabbrev sw w suda://%')
  vim.g.werewolf_day_themes = { 'peachpuff', 'morning' }
  vim.g.werewolf_night_themes = { 'deus', 'dracula', 'tokyonight', 'codemonkey', 'darkplus' }
  vim.g.werewolf_day_start = 8
  vim.g.werewolf_day_end = 15
end
return M
