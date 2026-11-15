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
opt.mouse = 'a'
-- Keep editor state in Neovim's state directory instead of the repository.
-- Coc recommends disabling backup files because some language servers inspect
-- the directory while a file is being written.
opt.backup = false
opt.writebackup = false
opt.list = true
opt.listchars = { tab = '| ', trail = '▫' }
opt.expandtab = false
opt.showmode = false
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
opt.termguicolors = true
-- 'confirm' is left at its default (off), as on master: `Q` (`:q`) and `:qa`
-- must raise E37 on a modified buffer instead of stopping at an interactive
-- prompt. master:general/settings.vim never set it, and the prompt changes what
-- the owner's `Q` shortcut does.
opt.jumpoptions = 'view'
opt.wildmode = 'longest:full,full'
opt.undolevels = 10000
-- Syntax highlighting is enabled by default; plug#end() also runs :syntax enable.
-- t_ut, t_Co and ttyfast are legacy Vim terminal options and are not exposed by
-- Neovim; termguicolors provides the supported equivalent.

local state_dir = vim.fn.stdpath('state')
local swap_dir = state_dir .. '/swap'
local undo_dir = state_dir .. '/undo'
for _, dir in ipairs({ swap_dir, undo_dir }) do
  vim.fn.mkdir(dir, 'p')
end
opt.directory = { swap_dir, '.' }
opt.undofile = true
opt.undodir = { undo_dir }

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

vim.api.nvim_create_autocmd('BufReadPost', {
  group = options_group,
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 1 and mark[1] <= line_count then
      pcall(vim.api.nvim_win_set_cursor, 0, { mark[1], mark[2] })
    end
  end,
})

vim.api.nvim_create_autocmd('BufWritePre', {
  group = options_group,
  callback = function(args)
    local buf = args.buf
    -- Trailing spaces are meaningful in Markdown hard line breaks. Also avoid
    -- touching terminal, prompt, and other special buffers.
    if not vim.bo[buf].modifiable or vim.bo[buf].buftype ~= ''
        or vim.bo[buf].filetype == 'markdown' or vim.bo[buf].binary then
      return
    end
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local changed = false
    for i, line in ipairs(lines) do
      local trimmed = line:gsub('%s+$', '')
      if trimmed ~= line then
        lines[i] = trimmed
        changed = true
      end
    end
    if changed then
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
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

-- cursorline costs ~25 %/key in a very large buffer. Measured on a 5000-line
-- .py buffer in a real 200x50 tmux TUI, 2000 `j` presses delivered as one burst
-- (3 on/off pairs): 1356/1345/1363 us per key with cursorline on, 1024/1061/1037
-- us with it off. Full repaint is unaffected (5.50 vs 5.44 ms per `redraw!`),
-- so the loss is per-key redraw of the highlighted line, not rendering cost.
-- Keep cursorline for normal buffers; drop it above 2000 lines.
vim.api.nvim_create_autocmd({ 'BufWinEnter', 'FileType' }, {
  group = options_group,
  callback = function(args)
    local buf = args.buf
    if not vim.api.nvim_buf_is_valid(buf) then return end
    -- 'cursorline' is window-local, so it must be set on every window that
    -- shows the buffer -- and set *both* ways: a window that once displayed a
    -- huge file keeps cursorline=false for the next small buffer otherwise.
    local large = vim.api.nvim_buf_line_count(buf) > 2000
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      vim.wo[win].cursorline = not large
    end
  end,
})
