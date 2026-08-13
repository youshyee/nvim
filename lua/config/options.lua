-- Editor options and general autocommands.
local opt = vim.opt
local g = vim.g

opt.clipboard = 'unnamedplus'
opt.autochdir = true
opt.autoindent = true
opt.background = 'dark'
opt.colorcolumn = '100'
opt.completeopt = { 'longest', 'noinsert', 'menuone', 'noselect', 'preview' }
opt.cursorline = true
opt.foldenable = true
opt.foldlevel = 99
opt.foldmethod = 'indent'
opt.formatoptions:remove({ 'c', 'r', 'o' })
opt.hidden = true
opt.ignorecase = true
opt.inccommand = 'split'
opt.indentexpr = ''
opt.laststatus = 2
opt.mouse = 'a'
opt.backup = false
opt.lazyredraw = true
opt.list = true
opt.listchars = { tab = '| ', trail = '▫' }
opt.expandtab = false
opt.showmode = false
opt.writebackup = false
opt.timeout = false
opt.number = true
opt.pumheight = 10
opt.relativenumber = true
opt.scrolloff = 8
opt.shiftwidth = 2
opt.shortmess:append('c')
opt.showcmd = true
opt.smartcase = true
opt.smartindent = true
opt.smarttab = true
opt.splitbelow = true
opt.splitright = true
opt.tabstop = 2
opt.ttimeoutlen = 0
opt.textwidth = 0
opt.updatetime = 300
opt.viewoptions = { 'cursor', 'folds', 'slash', 'unix' }
opt.virtualedit = 'block'
opt.visualbell = true
opt.wildmenu = true
opt.wrap = true
opt.showtabline = 2
opt.termguicolors = true
vim.cmd('syntax on')
-- t_ut, t_Co and ttyfast are legacy Vim terminal options and are not
-- exposed by Neovim; termguicolors provides the supported equivalent.
g.NVIM_TUI_ENABLE_TRUE_COLOR = 1

local config_dir = vim.fn.stdpath('config')
local backup_dir = config_dir .. '/tmp/backup'
local undo_dir = config_dir .. '/tmp/undo'
vim.fn.mkdir(backup_dir, 'p')
vim.fn.mkdir(undo_dir, 'p')
opt.backupdir = { backup_dir, '.' }
opt.directory = { backup_dir, '.' }
if vim.fn.has('persistent_undo') == 1 then
  opt.undofile = true
  opt.undodir = { undo_dir, '.' }
end

-- Terminal behavior and colors.
g.neoterm_autoscroll = 1
local terminal_colors = {
  '#000000', '#FF5555', '#50FA7B', '#F1FA8C', '#BD93F9', '#FF79C6',
  '#8BE9FD', '#BFBFBF', '#4D4D4D', '#FF6E67', '#5AF78E', '#F4F99D',
  '#CAA9FA', '#FF92D0', '#9AEDFE',
}
for i, color in ipairs(terminal_colors) do
  g['terminal_color_' .. (i - 1)] = color
end

vim.api.nvim_create_autocmd('BufReadPost', {
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 1 and mark[1] <= line_count then
      pcall(vim.api.nvim_win_set_cursor, 0, { mark[1], mark[2] })
    end
  end,
})

vim.api.nvim_create_autocmd('BufWritePre', {
  callback = function(args)
    local lines = vim.api.nvim_buf_get_lines(args.buf, 0, -1, false)
    local changed = false
    for i, line in ipairs(lines) do
      local trimmed = line:gsub('%s+$', '')
      if trimmed ~= line then
        lines[i] = trimmed
        changed = true
      end
    end
    if changed then
      vim.api.nvim_buf_set_lines(args.buf, 0, -1, false, lines)
    end
  end,
})

vim.api.nvim_create_autocmd('TermOpen', {
  pattern = 'term://*',
  callback = function()
    vim.cmd('startinsert')
  end,
})
