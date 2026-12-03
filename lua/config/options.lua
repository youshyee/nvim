-- Editor options and general autocommands.
local opt = vim.opt
local g = vim.g

opt.clipboard = 'unnamedplus'
-- Keep the working directory stable. vim-rooter changes it only when a
-- project root is detected, which is less surprising than `autochdir`.
opt.autochdir = false
opt.autoindent = true
opt.background = 'dark'
opt.colorcolumn = '100'
-- Coc and other completion sources manage the popup; avoid forcing preview
-- windows or inserting the first item before the user confirms it.
opt.completeopt = { 'menuone', 'noinsert', 'noselect' }
opt.cursorline = true
opt.foldenable = true
opt.foldlevel = 99
opt.foldmethod = 'indent'
-- formatoptions deliberately untouched: master:general/settings.vim:22 had
--   set formatoptions-=cro   " Stop newline continution of comments
-- but `-=` is ATOMIC in Vim and Neovim: flags are removed only when *every*
-- letter in the list is present. `r` and `o` are absent from the default `tcqj`,
-- so measured (`tcqj` + `-=cro` -> `tcqj`, `-=co` -> `tcqj`, `-=cq` -> `tj`),
-- that master line removed nothing. Master's live value was therefore `tcqj`,
-- with `c` (comment continuation) ON, which is the behaviour the owner has
-- always had. Porting it as an explicit `remove({ 'c', 'r', 'o' })` produced
-- `tqj` and changed Enter-after-comment behaviour; that is a deviation, not
-- parity, so it is removed here. To turn comment continuation off on purpose:
--   vim.opt.formatoptions:remove('c')
opt.hidden = true
opt.ignorecase = true
opt.inccommand = 'split'
opt.indentexpr = ''
opt.laststatus = 2
-- Static and expression-free on purpose: every `%{...}`/`%!` part is
-- re-evaluated on each redraw, which measured ~0.35-0.5 ms per cursor move
-- with vim-airline (see lua/config/plugins.lua).
opt.statusline = '%<%f %h%m%r%w %=%y  %l:%c  %p%%'
opt.mouse = 'a'
-- Keep editor state in Neovim's state directory instead of the repository.
-- Coc recommends disabling backup files because some language servers inspect
-- the directory while a file is being written.
opt.backup = false
opt.writebackup = false
opt.list = true
opt.listchars = { tab = '| ', trail = '▫' }
opt.expandtab = false
-- vim-airline was the only mode indicator; the built-in cmdline display is
-- free and adds no statusline expression.
opt.showmode = true
-- Mapping timeouts match master:general/settings.vim:38 (`set notimeout`) and
-- :54 (`set ttimeoutlen=0`). 'timeout' off means a lone first key of a multi-key
-- mapping (`z` of `zz`/`zx`/`z/`/`z;`, `<Space>` of the leader tree) waits for
-- the next key for as long as it takes, so a slow two-key sequence still fires
-- the mapping. With 'timeout' on and 'timeoutlen' 500 it did not: measured in a
-- TUI, `z` + 1.5 s + `z` left the `<++>` marker in place (the lone `z` was
-- discarded) while master deleted it, and the same split hit every multi-key
-- mapping. 'ttimeout' stays on with 'ttimeoutlen' 0, also as on master, so
-- <Esc> is processed immediately instead of being held as a possible prefix.
opt.timeout = false
opt.timeoutlen = 500
opt.ttimeout = true
opt.ttimeoutlen = 0
opt.number = true
opt.pumheight = 10
opt.relativenumber = true
-- Keep diagnostics and Git signs from shifting the text horizontally.
opt.signcolumn = 'yes'
opt.scrolloff = 8
opt.autoread = true
opt.sessionoptions = { 'buffers', 'curdir', 'folds', 'help', 'localoptions', 'tabpages', 'terminal', 'winsize', 'skiprtp' }
opt.shiftwidth = 2
opt.shortmess:append('c')
opt.showcmd = true
opt.smartcase = true
opt.smartindent = true
opt.smarttab = true
opt.splitbelow = true
opt.splitright = true
opt.tabstop = 2
opt.textwidth = 0
opt.updatetime = 200
-- Restored to master:general/settings.vim:59 (`viewoptions=cursor,folds,slash,unix`)
-- verbatim. `slash` and `unix` are documented deprecated in Neovim 0.12
-- (`:h 'viewoptions'`: "slash |deprecated| Always enabled. Uses `/` in
-- filenames", "unix |deprecated| Always enabled. Uses `\n` line endings"), so
-- they are redundant rather than merely no-ops, and :mkview with and without
-- them produced byte-identical view files here (561 bytes, diff empty). Keeping
-- master's string means the option value a script or `:set vop?` sees is
-- unchanged.
opt.viewoptions = { 'cursor', 'folds', 'slash', 'unix' }
opt.virtualedit = 'block'
opt.wrap = true
opt.showtabline = 2
-- Empty 'tabline' uses the built-in renderer; airline's tabline function is gone.
opt.tabline = ''
opt.termguicolors = true
-- 'confirm' is left at its default (off), as on master: `Q` (`:q`) and `:qa`
-- must raise E37 on a modified buffer instead of stopping at an interactive
-- prompt. master:general/settings.vim never set it, and the prompt changes what
-- the owner's `Q` shortcut does.
opt.jumpoptions = 'view'
opt.wildmode = 'longest:full,full'
opt.undolevels = 10000
-- Modern Neovim 0.12 performance & daily-use ergonomics.
opt.synmaxcol = 300
opt.redrawtime = 1500
opt.smoothscroll = true
opt.splitkeep = 'screen'
opt.diffopt:append({ 'linematch:60' })
opt.fillchars = { eob = ' ' }
if vim.fn.executable('rg') == 1 then
  opt.grepprg = 'rg --vimgrep --smart-case'
  opt.grepformat = '%f:%l:%c:%m'
end
-- Syntax highlighting is enabled by default; plug#end() also runs :syntax enable.
-- t_ut, t_Co and ttyfast are legacy Vim terminal options and are not exposed by
-- Neovim; termguicolors provides the supported equivalent.

local state_dir = vim.fn.stdpath('state')
local swap_dir = state_dir .. '/swap'
local undo_dir = state_dir .. '/undo'
pcall(vim.fn.mkdir, swap_dir, 'p')
pcall(vim.fn.mkdir, undo_dir, 'p')
if vim.fn.isdirectory(swap_dir) == 1 then
  opt.directory = { swap_dir, '.' }
else
  opt.directory = { '.' }
end
if vim.fn.isdirectory(undo_dir) == 1 then
  opt.undofile = true
  opt.undodir = { undo_dir }
else
  opt.undofile = false
end

-- Terminal behavior and colors.
local terminal_colors = {
  '#000000', '#FF5555', '#50FA7B', '#F1FA8C', '#BD93F9', '#FF79C6',
  '#8BE9FD', '#BFBFBF', '#4D4D4D', '#FF6E67', '#5AF78E', '#F4F99D',
  '#CAA9FA', '#FF92D0', '#9AEDFE',
}
for i, color in ipairs(terminal_colors) do
  g['terminal_color_' .. (i - 1)] = color
end

local options_group = vim.api.nvim_create_augroup('youshyee_options', { clear = true })

local SKIP_LAST_POS_FT = { gitcommit = true, gitrebase = true, svn = true, hgcommit = true }
vim.api.nvim_create_autocmd('BufReadPost', {
  group = options_group,
  callback = function(args)
    local buf = args.buf
    local ft = vim.bo[buf].filetype
    if ft == '' then
      ft = vim.filetype.match({ buf = buf }) or ''
    end
    if SKIP_LAST_POS_FT[ft] then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(buf, '"')
    local line_count = vim.api.nvim_buf_line_count(buf)
    if mark[1] > 1 and mark[1] <= line_count then
      pcall(vim.api.nvim_win_set_cursor, 0, { mark[1], mark[2] })
    end
  end,
})

local SKIP_TRIM_FT = { markdown = true, diff = true, gitcommit = true, patch = true }
vim.api.nvim_create_autocmd('BufWritePre', {
  group = options_group,
  callback = function(args)
    local buf = args.buf
    local file = args.match
    if type(file) == 'string' and file ~= '' and not file:match('^%w+://') then
      local dir = vim.fn.fnamemodify(file, ':p:h')
      if dir ~= '' and vim.fn.isdirectory(dir) == 0 then
        pcall(vim.fn.mkdir, dir, 'p')
      end
    end
    -- Trailing spaces are meaningful in Markdown hard line breaks and diffs.
    -- Also avoid touching terminal, prompt, binary, and large files.
    if not vim.bo[buf].modifiable or vim.bo[buf].buftype ~= ''
        or SKIP_TRIM_FT[vim.bo[buf].filetype] or vim.bo[buf].binary
        or vim.b[buf].large_file then
      return
    end
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local first_changed, last_changed
    for i, line in ipairs(lines) do
      local trimmed = line:gsub('%s+$', '')
      if trimmed ~= line then
        lines[i] = trimmed
        if not first_changed then first_changed = i end
        last_changed = i
      end
    end
    if first_changed then
      local slice = {}
      for i = first_changed, last_changed do
        slice[#slice + 1] = lines[i]
      end
      vim.api.nvim_buf_set_lines(buf, first_changed - 1, last_changed, false, slice)
    end
  end,
})

vim.api.nvim_create_autocmd('TermOpen', {
  group = options_group,
  pattern = 'term://*',
  callback = function()
    vim.cmd('startinsert')
  end,
})

-- Native highlight on yank (replaces legacy highlightyank plugin).
vim.api.nvim_create_autocmd('TextYankPost', {
  group = options_group,
  callback = function()
    vim.hl.on_yank({ timeout = 150 })
  end,
})

-- Keep split proportions balanced when the terminal window resizes.
vim.api.nvim_create_autocmd('VimResized', {
  group = options_group,
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd('silent! tabdo wincmd =')
    vim.cmd('silent! tabnext ' .. current_tab)
  end,
})

-- Check for external file edits on focus/window switches instead of polling on CursorHold.
vim.api.nvim_create_autocmd({ 'FocusGained', 'TermClose', 'TermLeave', 'BufEnter' }, {
  group = options_group,
  callback = function()
    if vim.bo.buftype == '' and vim.fn.getcmdwintype() == '' then
      vim.cmd('silent! checktime')
    end
  end,
})

-- Close utility windows quickly with `q` (buffer-local only).
vim.api.nvim_create_autocmd('FileType', {
  group = options_group,
  pattern = { 'help', 'qf', 'man', 'checkhealth', 'startuptime', 'query' },
  callback = function(args)
    vim.bo[args.buf].buflisted = false
    vim.keymap.set('n', 'q', '<Cmd>close<CR>', { buffer = args.buf, silent = true, nowait = true })
  end,
})

local BIGFILE_BYTES = 1.5 * 1024 * 1024
local BIGFILE_LINES = 10000

local function mark_large_file(buf)
  if vim.b[buf].large_file then
    return
  end
  vim.b[buf].large_file = true
  vim.bo[buf].swapfile = false
  vim.bo[buf].undofile = false
  vim.b[buf].rainbow_active = 0
  vim.b[buf].coc_enabled = 0
  vim.b[buf].gitgutter_enabled = 0
  vim.b[buf].autopairs_enabled = 0
  vim.bo[buf].syntax = 'OFF'
  if vim.api.nvim_get_current_buf() == buf then
    pcall(vim.cmd, 'syntax clear')
  end
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    if not vim.w[win].youshyee_bigfile_saved then
      vim.w[win].youshyee_bigfile_saved = {
        foldmethod = vim.wo[win].foldmethod,
        foldenable = vim.wo[win].foldenable,
      }
    end
    vim.wo[win].foldmethod = 'manual'
    vim.wo[win].foldenable = false
    vim.wo[win].cursorline = false
  end
end

vim.api.nvim_create_autocmd('BufReadPre', {
  group = options_group,
  callback = function(args)
    local name = args.match
    if type(name) == 'string' and name ~= '' then
      local stat = vim.uv.fs_stat(name)
      if stat and stat.size > BIGFILE_BYTES then
        mark_large_file(args.buf)
      end
    end
  end,
})

-- cursorline costs ~25 %/key in a very large buffer. Measured on a 5000-line
-- .py buffer in a real 200x50 tmux TUI, 2000 `j` presses delivered as one burst
-- (3 on/off pairs): 1356/1345/1363 us per key with cursorline on, 1024/1061/1037
-- us with it off. Full repaint is unaffected (5.50 vs 5.44 ms per `redraw!`),
-- so the loss is per-key redraw of the highlighted line, not rendering cost.
-- Keep cursorline for normal buffers; drop it above 2000 lines, and disable
-- heavy plugins/syntax above 10,000 lines or 1.5 MB.
vim.api.nvim_create_autocmd({ 'BufWinEnter', 'FileType' }, {
  group = options_group,
  callback = function(args)
    local buf = args.buf
    if not vim.api.nvim_buf_is_valid(buf) then return end
    local line_count = vim.api.nvim_buf_line_count(buf)
    if line_count > BIGFILE_LINES or vim.b[buf].large_file then
      mark_large_file(buf)
      return
    end
    -- 'cursorline' and fold options are window-local, so restore them on every
    -- window that shows a normal buffer after displaying a large file.
    local large = line_count > 2000
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      vim.wo[win].cursorline = not large
      local saved = vim.w[win].youshyee_bigfile_saved
      if saved then
        vim.wo[win].foldmethod = saved.foldmethod
        vim.wo[win].foldenable = saved.foldenable
        vim.w[win].youshyee_bigfile_saved = nil
      end
    end
  end,
})
