-- VS Code Neovim integration settings.
--
-- The VSCode* functions below are provided by vscode-neovim.  Keeping the
-- calls through vim.fn preserves the plugin's VimL API while the settings
-- themselves remain a native Lua module.

local M = {}

local function vscode_call(action)
  return vim.fn.VSCodeCall(action)
end

local function vscode_notify(action)
  return vim.fn.VSCodeNotify(action)
end

local function vscode_extension_notify(event, value, scope)
  return vim.fn.VSCodeExtensionNotify(event, value, scope)
end

local function split(direction, file)
  vscode_call(direction == 'h'
    and 'workbench.action.splitEditorDown'
    or 'workbench.action.splitEditorRight')

  if file ~= nil and file ~= '' then
    vscode_extension_notify('open-file', vim.fn.expand(file), 'all')
  end
end

local function split_new(direction, file)
  split(direction, (file == nil or file == '') and '__vscode_new__' or file)
end

local function close_other_editors()
  vscode_notify('workbench.action.closeEditorsInOtherGroups')
  vscode_notify('workbench.action.closeOtherEditors')
end

local function manage_editor_size(count, direction)
  -- Vim's "count ? count : 1" treats zero as false.
  local amount = (count ~= nil and count ~= 0) and count or 1
  for _ = 1, amount do
    vscode_notify(direction == 'increase'
      and 'workbench.action.increaseViewSize'
      or 'workbench.action.decreaseViewSize')
  end
end

-- This function doubles as the operatorfunc used by the <C-/> mappings.
-- With no arguments it starts g@; when g@ invokes it, Vim supplies the
-- operator type and the '[ / '] marks identify the range to send to VS Code.
local function vscode_commentary(...)
  local argc = select('#', ...)
  if argc == 0 then
    vim.go.operatorfunc = 'v:lua.vscodesetting_vscode_commentary'
    return 'g@'
  end

  local args = { ... }
  local line1, line2
  if argc > 1 then
    line1, line2 = args[1], args[2]
  else
    line1 = vim.fn.line("'[" )
    line2 = vim.fn.line("']")
  end

  vim.fn.VSCodeCallRange('editor.action.commentLine', line1, line2, 0)
end

-- v:lua operatorfunc callbacks must be globally addressable by name.
_G.vscodesetting_vscode_commentary = vscode_commentary

local function open_visual_range(action)
  vim.cmd('normal! gv')
  local mode = vim.fn.visualmode()
  if mode == 'V' then
    vim.fn.VSCodeNotifyRange(
      action,
      vim.fn.line('v'),
      vim.fn.line('.'),
      1)
  else
    local start_pos = vim.fn.getpos('v')
    local end_pos = vim.fn.getpos('.')
    vim.fn.VSCodeNotifyRangePos(
      action,
      start_pos[2],
      end_pos[2],
      start_pos[3],
      end_pos[3],
      1)
  end
end

local function open_vscode_commands_in_visual_mode()
  open_visual_range('workbench.action.showCommands')
end

local function open_which_key_in_visual_mode()
  open_visual_range('whichkey.show')
end

local function command(name, callback, opts)
  opts = vim.tbl_extend('force', opts or {}, { force = true })
  vim.api.nvim_create_user_command(name, callback, opts)
end

command('Split', function(opts)
  split('h', opts.args)
end, { nargs = '?', complete = 'file' })

command('Vsplit', function(opts)
  split('v', opts.args)
end, { nargs = '?', complete = 'file' })

command('New', function()
  split('h', '__vscode_new__')
end, { nargs = '?', complete = 'file' })

command('Vnew', function()
  split('v', '__vscode_new__')
end, { nargs = '?', complete = 'file' })

command('Only', function(opts)
  if opts.bang then
    close_other_editors()
  else
    vscode_notify('workbench.action.joinAllGroups')
  end
end, { bang = true })

local map = vim.keymap.set
local silent = { silent = true }
local function notify_map(mode, lhs, action)
  map(mode, lhs, function()
    vscode_notify(action)
  end, silent)
end

-- Better Navigation.
for _, mode in ipairs({ 'n', 'x' }) do
  notify_map(mode, '<C-j>', 'workbench.action.navigateDown')
  notify_map(mode, '<C-k>', 'workbench.action.navigateUp')
  notify_map(mode, '<C-h>', 'workbench.action.navigateLeft')
  notify_map(mode, '<C-l>', 'workbench.action.navigateRight')
end

map('n', 'gr', function()
  vscode_notify('editor.action.goToReferences')
end)

-- Calling VS Code's commentary command directly from a mapping can produce
-- duplicate comments when multiple cursors are active, hence g@ here.
map({ 'n', 'x' }, '<C-/>', vscode_commentary, { expr = true, silent = true })

map('n', '<C-w>_', function()
  vscode_notify('workbench.action.toggleEditorWidths')
end, silent)

map('n', '<Space>', function()
  vscode_notify('whichkey.show')
end, silent)
map('x', '<Space>', function()
  open_which_key_in_visual_mode()
end, silent)

map('x', '<C-P>', function()
  open_vscode_commands_in_visual_mode()
end, silent)

map('n', 'Q', function()
  vscode_notify('workbench.action.closeWindow')
end, silent)
map('n', 'S', function()
  vscode_notify('workbench.action.files.save')
end, silent)
map('n', 'za', function()
  vscode_notify('editor.toggleFold')
end, silent)

-- These are recursive mappings in the original VimL, allowing the
-- VSCodeCommentary plug mapping supplied by vscode-neovim to handle them.
map('x', 'z;', '<Plug>VSCodeCommentary', { remap = true })
map('n', 'z;', '<Plug>VSCodeCommentary', { remap = true })
map('n', 'z/', '<Plug>VSCodeCommentaryLine', { remap = true })

-- Expose the helpers for callers that need the same actions programmatically.
M.split = split
M.split_new = split_new
M.close_other_editors = close_other_editors
M.manage_editor_size = manage_editor_size
M.vscode_commentary = vscode_commentary
M.open_vscode_commands_in_visual_mode = open_vscode_commands_in_visual_mode
M.open_which_key_in_visual_mode = open_which_key_in_visual_mode

return M
