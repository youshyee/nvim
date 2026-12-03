-- Deterministic smoke tests for the Lua configuration.
-- Run through `-c 'luafile …'` (see run.sh): `-l` script mode makes third-party
-- `expand('<afile>')` autocmds raise E495/E5555, which never happens interactively.
-- The whole body is wrapped so a failed assertion exits non-zero with a traceback.
local function rhs(mode, lhs)
  return vim.fn.maparg(lhs, mode, false, true).rhs
end

-- maparg() returns the buffer-local entry first when one exists (auto-pairs'
-- <C-h> delete). For entries that must exist globally the buffer-local one has
-- to be skipped explicitly.
local function global_rhs(mode, lhs)
  for _, m in ipairs(vim.api.nvim_get_keymap(mode)) do
    -- nvim_get_keymap normalises control keys to upper case (<C-H>), so
    -- compare case-insensitively.
    if m.lhs:lower() == lhs:lower() and (m.buffer == 0 or m.buffer == nil) then return m.rhs end
  end
  return nil
end

local function assertions()
  -- Config-load health. `nvim -c 'luafile …'` keeps running after an error in
  -- init.lua (measured: a call to a nonexistent function exits 0), so a broken
  -- config used to produce a green suite. :messages is the only place that error
  -- text survives, so assert it here, before any test clears the list.
  local startup_messages = vim.fn.execute('messages')
  do
    local bad = startup_messages:match('Error in') or startup_messages:match('E5113')
      or startup_messages:match('Vim%(') or startup_messages:match('E%d+:')
    assert(not bad, 'config load must not emit errors; :messages at suite start = '
      .. vim.inspect(startup_messages))
    -- Any other startup output is a warning the user would see on every launch
    -- (a nagging plugin, a missing dependency, a plugin printing to :messages).
    -- A clean config says nothing at load time, so the list must be empty.
    assert(startup_messages == '',
      'config load must be silent; :messages at suite start = ' .. vim.inspect(startup_messages))
  end
  local o = vim.o
  assert(o.number and o.relativenumber and o.termguicolors and o.hidden)
  assert(not o.autochdir and o.signcolumn == 'yes')
  assert(o.list and o.wrap and o.splitbelow and o.splitright and o.cursorline)
  -- 'cursorline' is dropped above 2000 lines (it costs ~25 %/key there) and
  -- restored for ordinary buffers: it is window-local, so a window that once
  -- showed a huge file must not keep the small-buffer setting off.
  do
    local big, small = vim.fn.tempname() .. '_big.txt', vim.fn.tempname() .. '_small.txt'
    local lines = {}
    for i = 1, 2501 do lines[i] = 'line ' .. i end
    vim.fn.writefile(lines, big)
    vim.fn.writefile({ 'a', 'b', 'c' }, small)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(big))
    assert(vim.fn.line('$') > 2000, 'the large fixture must really be large')
    assert(vim.wo.cursorline == false, 'cursorline must be off above 2000 lines')
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(small))
    assert(vim.wo.cursorline == true, 'cursorline must come back for a normal buffer')
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(big))
    assert(vim.wo.cursorline == false, 'and off again when the big buffer returns')
    vim.cmd('silent! bwipeout! ' .. vim.fn.bufnr(big))
    vim.cmd('silent! bwipeout! ' .. vim.fn.bufnr(small))
    vim.fn.delete(big)
    vim.fn.delete(small)
  end
  assert(vim.opt_global.tabstop:get() == 2 and vim.opt_global.shiftwidth:get() == 2 and not vim.opt_global.expandtab:get())
  assert(o.foldmethod == 'indent' and o.foldlevel == 99 and (o.updatetime == 1 or o.updatetime == 200 or o.updatetime == 300))
  assert(not o.confirm and o.autoread and o.jumpoptions == 'view' and o.undolevels == 10000,
    "'confirm' must stay off like master: a dirty-buffer quit has to fail with E37, not prompt")
  do
    -- Behaviour, not just the option value: `:q` on a modified buffer must raise
    -- E37 and leave the buffer loaded and modified. With 'confirm' on it printed
    -- "Save changes to …?" and waited instead (measured on a dirty buffer in a
    -- TUI), which is a different outcome for the same `Q` mapping.
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { 'dirty' })
    vim.api.nvim_set_current_buf(buf)
    local ok, err = pcall(vim.cmd, 'q')
    assert(not ok, ':q on a modified buffer must fail (got ok)')
    assert(tostring(err):find('E37', 1, true) ~= nil,
      ':q on a modified buffer must raise E37 (got ' .. tostring(err) .. ')')
    assert(vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified,
      'a failed :q must leave the buffer loaded and modified')
    vim.cmd('silent! enew!')
    vim.cmd('silent! bwipeout! ' .. buf)
  end
  assert(o.wildmode == 'longest:full,full' and o.sessionoptions:find('skiprtp') ~= nil)
  -- master:general/settings.vim:59 had `viewoptions=cursor,folds,slash,unix`.
  -- The two extra members are documented deprecated (always on), but the option
  -- *value* is user-visible (`:set vop?`, scripts), so master's string is pinned.
  assert(o.viewoptions == 'cursor,folds,slash,unix',
    'viewoptions must match master verbatim (got ' .. vim.inspect(o.viewoptions) .. ')')
  local fo = vim.opt_global.formatoptions:get()
  -- Mapping timeouts must match master:general/settings.vim:38 (`set notimeout`)
  -- and :54 (`set ttimeoutlen=0`). 'timeout' being off is the part that matters:
  -- with it on, a multi-key mapping whose second key arrives later than
  -- 'timeoutlen' is silently split (`z` + 1.5 s + `z` on a `<++>` line left the
  -- marker in place; measured in a TUI). 'timeoutlen' is kept at 500 because
  -- which-key documents that value; it is inert while 'timeout' is off for
  -- mappings and only bounds ambiguous-prefix resolution.
  assert(not vim.opt_global.timeout:get(),
    "'timeout' must be off (master: set notimeout) so a slow multi-key mapping still completes")
  assert(vim.opt_global.timeoutlen:get() == 500, 'timeoutlen must stay at which-key\'s documented 500')
  assert(vim.opt_global.ttimeout:get() and vim.opt_global.ttimeoutlen:get() == 0,
    'ttimeoutlen must be 0 like master, so <Esc> is not held as a mapping prefix')
  -- formatoptions must match master's LIVE value, `tcqj`. master had
  -- `set formatoptions-=cro` but `-=` is ATOMIC: a flag is removed only when every
  -- letter of the list is present, and `r`/`o` are absent from the default `tcqj`,
  -- so that line removed nothing (measured: tcqj + -=cro -> tcqj, -=co -> tcqj,
  -- -=cq -> tj). Master therefore ran with `c` (comment continuation) ON. Do not
  -- "fix" this from the misleading master line: asserting not fo.c would be wrong.
  assert(fo.t and fo.c and fo.q and fo.j, 'formatoptions must stay at master\'s tcqj (got ' .. tostring(fo) .. ')')
  assert(vim.g.mapleader == ' ' and vim.g.maplocalleader == '\\')
  assert(type(vim.g.mkdp_browser) == 'string' and vim.g.mkdp_browser ~= '')
  -- A bare count cannot detect a swap. Pin the membership instead.
  local plugin_names = {
    'antovim', 'auto-pairs', 'bclose.vim', 'bullets.vim', 'coc.nvim', 'colorschemes',
    'copilot.lua', 'emmet-vim', 'fzf', 'fzf.vim',
    'gruvbox', 'markdown-preview.nvim', 'molokai', 'rainbow', 'ranger.vim', 'suda.vim',
    'tabular', 'tcomment_vim', 'tokyonight.nvim', 'undotree',
    'vim-autoformat', 'vim-bookmarks', 'vim-closetag', 'vim-deus', 'vim-devicons',
    'vim-dracula', 'vim-easymotion', 'vim-eunuch', 'vim-floaterm', 'vim-fugitive',
    'vim-gitgutter', 'vim-markdown-toc', 'vim-maximizer', 'vim-pdf', 'vim-polyglot',
    'vim-repeat', 'vim-rooter',
    'vim-speeddating', 'vim-startify', 'vim-subversive', 'vim-surround', 'vim-table-mode',
    'vim-visual-multi', 'vim-which-key', 'vimtex', 'wildfire.vim',
  }
  do
    local names = vim.tbl_keys(vim.g.plugs)
    table.sort(names)
    table.sort(plugin_names)
    assert(vim.deep_equal(names, plugin_names),
      'declared plugin set changed: extras ' .. vim.inspect(vim.tbl_filter(function(n)
        return not vim.tbl_contains(names, n) end, plugin_names))
        .. ', unexpected ' .. vim.inspect(vim.tbl_filter(function(n)
          return not vim.tbl_contains(plugin_names, n) end, names)))
  end
  for _, name in ipairs({ 'fzf', 'coc.nvim', 'markdown-preview.nvim', 'vim-visual-multi' }) do
    assert(vim.g.plugs[name] and vim.fn.isdirectory(vim.g.plugs[name].dir) == 1, name .. ' plugin missing')
  end
  assert(vim.fn.type(vim.g.plugs.fzf['do']) == 2)
  assert(vim.fn.type(vim.g.plugs['markdown-preview.nvim']['do']) == 2)
  assert(vim.g.plugs['coc.nvim'].branch == 'release' and vim.g.plugs['vim-visual-multi'].branch == 'master')
  assert(vim.fn.exists(':Files') == 2 and vim.fn.exists(':Rg') == 2 and vim.fn.exists(':RG') == 2)
  assert(vim.fn.exists(':GGrep') == 2 and vim.fn.exists(':Format') == 2 and vim.fn.exists(':Fold') == 2)
  assert(vim.fn.exists(':OR') == 2 and vim.fn.exists(':RunFile') == 2 and vim.fn.exists(':ConfigHealth') == 2)
  assert(vim.fn.exists(':AsyncTaskFzf') == 0 and vim.fn.exists(':AsyncRun') == 0 and vim.fn.exists(':AsyncTask') == 0, 'asyncrun/asynctasks commands must be gone')
  -- Shortcut parity with the Vimscript branch is a contract: every key master
  -- remapped must still be remapped here with master's rhs. The earlier version
  -- of this file asserted the OPPOSITE (`;`, `K`, `J`, `S`, `<C-r>` unmapped),
  -- which encoded an audit deviation as intent; those assertions were wrong.
  assert(rhs('n', ';') == ':', 'master: noremap ; :')
  assert(rhs('n', 'j') == 'gj' and rhs('n', 'k') == 'gk')
  assert(rhs('n', 'K') == '5k' and rhs('n', 'J') == '5j', 'master: nnoremap K 5k / J 5j')
  assert(rhs('n', 'S') == ':w<CR>' and rhs('n', '<C-r>') == ':call CompileRunGcc()<CR>',
    'master: noremap S :w / <C-R> :call CompileRunGcc()')
  assert(rhs('n', 'Q') == ':q<CR>', 'master: noremap Q :q')
  assert(rhs('n', '<C-s>') == ':w<CR>' and rhs('n', '<C-q>') == ':q<CR>', '<C-s>/<C-q> write/quit')
  for _, key in ipairs({ 'H', 'L', 'W', 'B', 'U', '`', 'n', 'N', '<Bar>', ';', 'Q', 'S' }) do
    assert(rhs('n', key) ~= nil and rhs('x', key) ~= nil and rhs('o', key) ~= nil,
      'master used `noremap` for ' .. key .. ': Normal, Visual, Select and Operator-pending must all be mapped')
  end
  assert(vim.fn.maparg('`', 's', false, true).rhs == '~', 'Select mode gets ` ~ too')
  assert(vim.fn.maparg('<M-1>', 'x', false, true).rhs == '1gt' and rhs('o', '<M-1>') == '1gt'
    and rhs('s', '<M-1>') == '1gt', 'master: noremap <M-1> 1gt covers visual/select/op-pending')
  -- master:init.vim mapped Insert-mode <C-j> -> <C-n> and <C-k> -> <C-p>. The Lua
  -- migration dropped both; restored as a recursive alias so coc's global <C-n>/<C-p>
  -- popup handlers still run (a noremap would bypass them, verified by measurement).
  assert(rhs('i', '<C-j>') == '<C-n>' and rhs('i', '<C-k>') == '<C-p>',
    'insert <C-j>/<C-k> completion navigation (got ' .. tostring(rhs('i', '<C-j>')) ..
      ' / ' .. tostring(rhs('i', '<C-k>')) .. ')')
  assert(vim.fn.maparg('<C-j>', 'i', false, true).noremap == 0, '<C-j> must be recursive (remap)')
  assert(vim.fn.maparg('<C-k>', 'i', false, true).noremap == 0, '<C-k> must be recursive (remap)')
  assert(vim.fn.maparg('<C-j>', 'i', false, true).desc == 'Next completion item')
  assert(vim.fn.maparg('<C-k>', 'i', false, true).desc == 'Previous completion item')
  -- Buffer-local maps still take precedence: a buffer-local <C-j> hides the global
  -- one (this is how auto-pairs overrides insert <C-h>, for example).
  vim.api.nvim_buf_set_keymap(0, 'i', '<C-j>', '<C-R>=1<CR>', { noremap = true, silent = true })
  do
    local bj = vim.fn.maparg('<C-j>', 'i', false, true)
    assert(bj.buffer == 1 and bj.rhs == '<C-R>=1<CR>', 'buffer-local <C-j> must win over the global alias')
    vim.api.nvim_buf_del_keymap(0, 'i', '<C-j>')
  end
  assert(vim.fn.maparg('<C-j>', 'i', false, true).buffer == 0, 'global <C-j> returns after the local map is deleted')
  assert(rhs('t', '<C-h>') == '<C-\\><C-n><C-w>h' and rhs('t', '<C-l>') == '<C-\\><C-n><C-w>l',
    'terminal <C-h>/<C-l> leave terminal mode and navigate')
  -- Behavioural checks for the multi-mode movement maps, so a swapped rhs is
  -- caught even though the rhs strings are not pinned. (H<->L and W<->B swaps
  -- both left the maparg assertions green.)
  do
    vim.cmd('silent! enew')
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'abcdefghijklmnop' })
    local function feed_col(key)
      vim.api.nvim_win_set_cursor(0, { 1, 6 })
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key, true, false, true), 'tx', false)
      return vim.api.nvim_win_get_cursor(0)[2]
    end
    assert(feed_col('H') == 0, 'H must move to the start of the line (col ' .. feed_col('H') .. ')')
    assert(feed_col('L') == 15, 'L must move to the end of the line (col ' .. feed_col('L') .. ')')
    assert(feed_col('W') == 15 and feed_col('B') == 0, 'W/B must move 5 words, not one')
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'abc' })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('`', true, false, true), 'tx', false)
    assert(vim.api.nvim_get_current_line() == 'Abc',
      '` must toggle case at the cursor (line ' .. vim.api.nvim_get_current_line() .. ')')
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'foo', 'foo', 'foo' })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.cmd('silent! nohlsearch')
    local feed = function(keys) vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), 'tx', false) end
    feed('/foo<CR>')
    local after_search = vim.api.nvim_win_get_cursor(0)[1]
    feed('n')
    local after_n = vim.api.nvim_win_get_cursor(0)[1]
    assert(after_search >= 2, 'the fixture search must land on a match (line ' .. after_search .. ')')
    assert(after_n == after_search + 1,
      'n must jump to the next match: ' .. after_search .. ' -> ' .. after_n)
    vim.cmd('silent! bwipeout!')
  end

  -- Window navigation (regression: the old ipairs loop over a string-keyed table
  -- iterated zero times, leaving Normal-mode <C-h/j/k/l> unmapped).
  for _, d in ipairs({ 'h', 'j', 'k', 'l' }) do
    assert(rhs('n', '<C-' .. d .. '>') == '<C-w>' .. d, 'normal <C-' .. d .. '> window map')
    assert(rhs('t', '<C-' .. d .. '>') == '<C-\\><C-n><C-w>' .. d, 'terminal <C-' .. d .. '> window map')
  end
  vim.cmd('silent split')
  vim.cmd('silent wincmd t')
  local top_win = vim.fn.winnr()
  vim.cmd('execute "normal \\<C-j>"')
  assert(vim.fn.winnr() ~= top_win, 'normal <C-j> should move window focus')
  vim.cmd('silent only')

  -- Plugin settings that are measured to matter.
  assert(vim.g.rainbow_active == 1)
  assert(vim.g.AutoPairsMapSpace == 0)
  -- Plugin globals whose loss changes user-visible behaviour but that nothing
  -- else observes: gitgutter's suppression of its own maps and signs, polyglot's
  -- python highlighting, which-key's normal-mode trigger.
  assert(vim.g.gitgutter_map_keys == 0 and vim.g.gitgutter_signs == 0,
    'gitgutter must not install its own maps/signs (map_keys=' .. tostring(vim.g.gitgutter_map_keys)
      .. ', signs=' .. tostring(vim.g.gitgutter_signs) .. ')')
  assert(vim.g.python_highlight_all == 1, 'polyglot python_highlight_all must be set')
  assert(rhs('n', '<Space>'):find("WhichKey '<Space>'", 1, true) ~= nil,
    'normal <Space> must open normal-mode which-key (got ' .. tostring(rhs('n', '<Space>')) .. ')')
  -- Unused language providers must stay disabled: enabling them makes
  -- :checkhealth report a missing npm/gem/cpan package and, for Node, spawn a
  -- host process. Each flag must be explicitly 0, not merely unset.
  -- The configured host interpreter must actually be usable: pointing it at a
  -- python without pynvim makes every python-backed feature raise E5108 (this
  -- machine has such a venv first on $PATH), and the g: value alone looks fine.
  do
    local prog = vim.g.python3_host_prog
    local out = vim.fn.system({ prog, '-c', 'import pynvim' })
    assert(vim.v.shell_error == 0 and out == '',
      'python3_host_prog (' .. tostring(prog) .. ') must import pynvim (exit '
        .. vim.v.shell_error .. ', output ' .. out .. ')')
  end
  assert(vim.g.loaded_node_provider == 0 and vim.g.loaded_perl_provider == 0
      and vim.g.loaded_ruby_provider == 0,
    'node/perl/ruby providers must be disabled (got '
      .. tostring(vim.g.loaded_node_provider) .. '/' .. tostring(vim.g.loaded_perl_provider)
      .. '/' .. tostring(vim.g.loaded_ruby_provider) .. ')')
  -- auto-pairs must keep owning insert-mode <CR> expansion, as at 7ccb6ef.
  -- The audit's `g:AutoPairsMapCR = 0` is reverted: it changed Enter behaviour.
  assert(vim.g.AutoPairsMapCR == 1 or vim.g.AutoPairsMapCR == nil,
    'auto-pairs must own <CR> expansion (got ' .. tostring(vim.g.AutoPairsMapCR) .. ')')
  do
    -- Observable contract: with the cursor inside `()`, feeding <CR> expands the
    -- pair into three lines and parks the cursor on the empty middle line.
    local tmp = vim.fn.tempname() .. '.py'
    vim.fn.writefile({ 'foo()' }, tmp)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(tmp))
    vim.bo.filetype = 'python'
    vim.api.nvim_exec_autocmds('FileType', { buffer = 0 })
    assert(vim.fn.maparg('<CR>', 'i', false, true).rhs:find('AutoPairsReturn', 1, true) ~= nil,
      'insert <CR> must route through AutoPairsReturn')
    vim.api.nvim_win_set_cursor(0, { 1, 4 })
    vim.cmd('silent! messages clear')
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('i<CR>', true, false, true), 'tx', false)
    vim.cmd('silent! stopinsert')
    local after = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    assert(after[1] == 'foo(' and after[2] == '' and after[3] == ')',
      'insert <CR> inside () must expand the pair: ' .. vim.inspect(after))
    vim.cmd('silent! messages clear')
    vim.fn.delete(tmp)
  end
  local blame = rhs('n', '\\gb')
  assert(blame == ':Git blame<CR>' or blame == '<Cmd>Git blame<CR>', '\\gb should run :Git blame')
  assert(not blame:lower():match('gblame'), 'no mapping may reference :Gblame')
  -- Deferred plugins expose vim-plug command shims and keep their trigger.
  -- GitGutter and table-mode are deliberately NOT in this list any more: both
  -- are eager (master parity), see the assertions below.
  for _, command in ipairs({ 'UndotreeToggle', 'MaximizerToggle', 'TComment', 'Tabularize', 'Autoformat' }) do
    assert(vim.fn.exists(':' .. command) == 2, command .. ' deferred command shim')
  end
  -- GitGutter must be EAGER: lazy loading made the first `\h` press a no-op.
  -- The shim loads the plugin and runs the command in one keypress, but
  -- hunk#preview returns early while the buffer's repo path is still the async
  -- placeholder, and only the plugin's own BufEnter autocmd fills that in.
  -- Measured in a TUI (tmux 200x50, live config): with `on=` the first `\h`
  -- left 1 window. Eager loading removes the shim half of that delay (one
  -- keypress does load+run), but the async repo-path half remains: pressing `\h`
  -- in the same event-loop tick as the buffer read still no-ops (measured
  -- headless: 0 ms -> 1 window, >= 2 ms -> preview), on master too. The TUI
  -- first press opens the preview because real keypresses are always later than
  -- the repo probe; that is what the probe below pins. Cost measured at
  -- 0.86 ms self (median of 9 startuptime runs).
  do
    assert(vim.g.plugs['vim-gitgutter'] and vim.g.plugs['vim-gitgutter'].on == nil,
      'vim-gitgutter must not be deferred: a lazy load makes the first \\h a no-op')
    assert(vim.g.loaded_gitgutter == 1, 'vim-gitgutter must be loaded at startup')
    for _, command in ipairs({
      'GitGutter', 'GitGutterFold', 'GitGutterPreviewHunk', 'GitGutterNextHunk',
      'GitGutterPrevHunk', 'GitGutterStageHunk', 'GitGutterUndoHunk',
      'GitGutterSignsToggle', 'GitGutterLineHighlightsToggle',
    }) do
      assert(vim.fn.exists(':' .. command) == 2, command .. ' must exist at startup')
    end
    -- The behaviour probe lives at the end of the file: pressing a hunk command
    -- loads vim-repeat's autoload, which installs global `.`/`u` maps, and the
    -- bare-map guard above must see the startup state, not post-interaction state.
  end
  -- table-mode must be EAGER too. Lazy loading it left `E31: No such mapping`
  -- in v:errmsg after :TableModeToggle: vim-plug's shim replays BufRead when it
  -- loads a plugin that ships ftplugin/, and that replay executes Neovim
  -- runtime's markdown b:undo_ftplugin, whose `sil! exe "nunmap <buffer> ]]"`
  -- does not suppress E31 (only a literal `sil! nunmap` does). table-mode is the
  -- only deferred plugin with an ftplugin/ dir, so making it eager removes the
  -- replay path entirely. Verified with -V9 in the live config.
  do
    assert(vim.g.plugs['vim-table-mode'] and vim.g.plugs['vim-table-mode'].on == nil,
      'vim-table-mode must not be deferred: the shim replay leaves E31 in v:errmsg')
    assert(vim.g.loaded_table_mode == 1, 'vim-table-mode must be loaded at startup')
    -- The behaviour probe (errmsg left clean after a toggle) lives at the end of
    -- the file, after the bare-map guard has inspected the startup map set.
  end
  for _, name in ipairs({
    'undotree', 'vim-maximizer', 'tcomment_vim', 'tabular',
    'vim-autoformat', 'suda.vim',
    'vim-easymotion', 'vim-floaterm',
  }) do
    assert(vim.g.plugs[name] and vim.g.plugs[name].on ~= nil, name .. ' should be deferred')
  end
  for _, name in ipairs({
    'emmet-vim', 'vim-closetag', 'bullets.vim', 'vimtex',
    'markdown-preview.nvim', 'vim-markdown-toc',
  }) do
    assert(vim.g.plugs[name] and vim.g.plugs[name]['for'] ~= nil, name .. ' should be ft-deferred')
  end
  for _, key in ipairs({ '<F1>', '<F2>', '<F3>', '<F4>' }) do
    assert(rhs('n', key) ~= nil and rhs('t', key) ~= nil, 'floaterm key ' .. key .. ' must be mapped in n and t modes')
  end
  for _, mode in ipairs({ 'n', 'x', 'o' }) do
    assert(rhs(mode, "'") == '<Plug>(easymotion-bd-f)', "easymotion ' map in mode " .. mode)
  end
  assert(vim.fn.maparg('<Plug>(easymotion-bd-f)', 'n') ~= '', 'easymotion <Plug> shim must exist at startup')
  -- vim-eunuch must stay eager: its plugin file installs the insert <CR>
  -- wrapper that expands a "#!" shebang into the interpreter (7ccb6ef parity).
  assert(vim.g.plugs['vim-eunuch'] and vim.g.plugs['vim-eunuch'].on == nil,
    'vim-eunuch must not be deferred: it owns the insert <CR> shebang wrapper')
  assert(vim.g.loaded_eunuch == 1, 'vim-eunuch must be loaded at startup')
  local global_cr
  for _, m in ipairs(vim.api.nvim_get_keymap('i')) do
    if m.lhs == '<CR>' then global_cr = m.rhs end
  end
  assert(global_cr and global_cr:find('EunuchNewLine', 1, true) ~= nil,
    'insert <CR> must run through EunuchNewLine: ' .. vim.inspect(global_cr))
  assert(vim.g.plugs['vim-bbye'] == nil and vim.g.plugs['terminus'] == nil and vim.g.plugs['vim-textobj-user'] == nil)
  assert(vim.fn.exists('*plug#load') == 1, 'vim-plug must expose plug#load for the lazy guards')
  assert(vim.fn.maparg('<C-g>', 'x', false, true).callback ~= nil, 'Visual <C-g> must map to gpt refine')
  assert(vim.fn.maparg('<C-p>', 'x', false, true).callback ~= nil, 'Visual <C-p> must map to gpt prompt_refine')
  assert(vim.fn.maparg('<C-g>', 'i', false, true).callback ~= nil, 'Insert <C-g> must map to gpt complete')
  assert(vim.fn.maparg('<C-g>p', 'n', false, true).lhs == nil, 'Old <C-g>p normal map must be removed')
  assert(vim.fn.maparg('<C-g>p', 'x', false, true).lhs == nil, 'Old <C-g>p visual map must be removed')
  assert(vim.fn.maparg('<C-g>p', 'i', false, true).lhs == nil, 'Old <C-g>p insert map must be removed')
  assert(vim.fn.maparg('<C-G>s', 'i', false, true).lhs == nil, 'Insert <C-G>s prefix must be cleared so bare <C-g> fires with notimeout')
  assert(vim.fn.maparg('<C-G>S', 'i', false, true).lhs == nil, 'Insert <C-G>S prefix must be cleared so bare <C-g> fires with notimeout')
  assert(vim.fn.exists(':GptRefine') == 2 and vim.fn.exists(':GptPromptRefine') == 2
    and vim.fn.exists(':GptComplete') == 2 and vim.fn.exists(':GptCancel') == 2,
    'Gpt user commands must be registered')
  assert(vim.g.copilot_enabled == nil and vim.g.copilot_no_tab_map == nil,
    'copilot.vim globals must be gone; copilot.lua owns its own state')
  assert(vim.fn.maparg('<Tab>', 'i', false, true).rhs == 'v:lua.CocTab()', 'Coc owns insert Tab')

  -- 'statusline' must stay static: `%{...}`/`%!...` parts are re-evaluated on
  -- every redraw, which is the cost removing vim-airline targeted.
  assert(vim.o.statusline ~= '' and vim.o.statusline:find('%{', 1, true) == nil
      and vim.o.statusline:find('%!', 1, true) == nil,
    'statusline must be static, got: ' .. vim.o.statusline)

  local path = vim.api.nvim_buf_get_name(0)
  vim.bo.filetype = 'markdown'
  vim.api.nvim_exec_autocmds('FileType', { buffer = 0 })
  assert(vim.wo.spell, 'markdown buffers should enable spell')
  vim.bo.filetype = 'tex'
  vim.api.nvim_exec_autocmds('FileType', { buffer = 0 })
  assert(vim.wo.spell, 'LaTeX buffers should enable spell')
  vim.bo.filetype = 'markdown'
  vim.api.nvim_exec_autocmds('FileType', { buffer = 0 })
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'trailing whitespace   ' })
  vim.cmd('write! ' .. vim.fn.fnameescape(path))
  assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == 'trailing whitespace   ', 'Markdown hard breaks must be preserved')
  vim.bo.filetype = 'text'
  vim.cmd('write! ' .. vim.fn.fnameescape(path))
  assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == 'trailing whitespace', 'text trailing whitespace should be trimmed')

  -- BufWritePre trimming must skip binary buffers.
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'ab  ', 'cd  ' })
  vim.bo.binary = true
  vim.cmd('write! ' .. vim.fn.fnameescape(path))
  assert(vim.api.nvim_buf_get_lines(0, 0, -1, false)[1] == 'ab  ', 'binary buffers must not be trimmed')
  vim.bo.binary = false
  vim.fn.delete(path)

  -- The 14 markdown snippet maps are buffer-local and installed by
  -- lua/config/snippets.lua on FileType; a dropped require or a broken rhs is
  -- otherwise invisible. Values mirror that table verbatim (maparg returns the
  -- stored, unexpanded rhs).
  do
    local snippets = {
      [',n'] = '---<CR><CR>',
      [',b'] = '**** <++><Esc>F*hi',
      [',s'] = '~~~~ <++><Esc>F~hi',
      [',i'] = '** <++><Esc>F*i',
      [',d'] = '`` <++><Esc>F`i',
      [',c'] = '```<CR><++><CR>```<CR><CR><++><Esc>4kA',
      [',m'] = '- [ ]',
      [',p'] = '![](<++>) <++><Esc>F[a',
      [',a'] = '[](<++>) <++><Esc>F[a',
      [',1'] = '#<Space><CR><++><Esc>kA',
      [',2'] = '##<Space><CR><++><Esc>kA',
      [',3'] = '###<Space><CR><++><Esc>kA',
      [',4'] = '####<Space><CR><++><Esc>kA',
      [',l'] = '--------<CR>',
    }
    local md = vim.fn.tempname() .. '.md'
    vim.fn.writefile({ '# t' }, md)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(md))
    local wrong = {}
    local n = 0
    for lhs, want in pairs(snippets) do
      n = n + 1
      local m = vim.fn.maparg(lhs, 'i', false, true)
      if m.rhs ~= want then
        wrong[#wrong + 1] = lhs .. ' rhs=' .. tostring(m.rhs) .. ' want=' .. want
      elseif m.buffer ~= 1 then
        wrong[#wrong + 1] = lhs .. ' is not buffer-local (buffer=' .. tostring(m.buffer) .. ')'
      end
    end
    assert(#wrong == 0, 'markdown snippet maps wrong: ' .. table.concat(wrong, '; '))
    assert(n == 14, 'the snippet table must keep 14 maps (got ' .. n .. ')')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(md)
  end

  -- :ConfigHealth must actually report the dependency table (its body was
  -- previously never executed). rg/fzf/git are expected on this machine.
  do
    local captured
    local notify = vim.notify
    vim.notify = function(msg) captured = msg end
    local ok = pcall(vim.cmd, 'ConfigHealth')
    vim.notify = notify
    assert(ok, ':ConfigHealth must not raise')
    assert(type(captured) == 'string', ':ConfigHealth must notify a report (got ' .. tostring(captured) .. ')')
    for _, label in ipairs({ 'ripgrep', 'fzf', 'Git', 'Python 3' }) do
      assert(captured:find(label .. ': available', 1, true),
        ':ConfigHealth must report ' .. label .. ' available; report was: ' .. captured:gsub('\n', ' | '))
    end
  end

  -- :RunFile on a python buffer must launch the interpreter in a terminal and
  -- the script must actually run. This is the only branch testable without a
  -- browser, a JVM or a Go toolchain; it is the cheapest guard against the
  -- whole function being a no-op.
  do
    local py = vim.fn.tempname() .. '.py'
    vim.fn.writefile({ 'print("RUNFILE_MARKER_OK")' }, py)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(py))
    local started = vim.fn.reltime()
    local ok = pcall(vim.cmd, 'RunFile')
    local seen = vim.wait(1500, function()
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[b].buftype == 'terminal' and vim.api.nvim_buf_is_loaded(b) then
          for _, line in ipairs(vim.api.nvim_buf_get_lines(b, 0, -1, false)) do
            if line:find('RUNFILE_MARKER_OK', 1, true) then return true end
          end
        end
      end
      return false
    end, 25)
    assert(ok, ':RunFile on python must not raise')
    local term
    for _, b in ipairs(vim.api.nvim_list_bufs()) do
      if vim.bo[b].buftype == 'terminal' then term = b end
    end
    assert(term, ':RunFile on python must open a terminal buffer')
    assert(seen, ':RunFile must execute the python script; terminal held: '
      .. vim.inspect(vim.api.nvim_buf_get_lines(term, 0, -1, false)))
    -- Cleanup: stop the job before deleting, so the scratch terminal does not
    -- outlive the test (a killed nvim would otherwise leave it running).
    local job = vim.b[term].terminal_job_id
    if job then pcall(vim.fn.jobstop, job) end
    vim.wait(300, function() return false end)
    pcall(vim.api.nvim_buf_delete, term, { force = true })
    vim.cmd('silent! only')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(py)
    assert(vim.fn.reltimefloat(vim.fn.reltime(started)) < 5.0, 'the RunFile test must stay cheap')
  end

  -- The markdown branch: :RunFile must invoke :MarkdownPreview when the command
  -- exists. Recorded through a vim.cmd spy (no browser is launched).
  do
    local md = vim.fn.tempname() .. '.md'
    vim.fn.writefile({ '# t' }, md)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(md))
    local calls = {}
    local real = vim.cmd
    vim.cmd = function(c, ...)
      if type(c) == 'string' then calls[#calls + 1] = c else return real(c, ...) end
    end
    local ok = pcall(CompileRunGcc)
    vim.cmd = real
    assert(ok, 'CompileRunGcc on markdown must not raise')
    local preview = false
    for _, c in ipairs(calls) do if c == 'MarkdownPreview' then preview = true end end
    assert(preview, 'markdown :RunFile must run :MarkdownPreview (commands seen: '
      .. table.concat(calls, ',') .. ')')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(md)
  end

  -- The zsh branch: :RunFile on a zsh buffer must launch zsh, not bash.
  do
    local zshf = vim.fn.tempname() .. '.zsh'
    vim.fn.writefile({ 'echo ok' }, zshf)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(zshf))
    vim.bo.filetype = 'zsh'
    local calls = {}
    local real = vim.cmd
    vim.cmd = function(c, ...)
      if type(c) == 'string' then calls[#calls + 1] = c else return real(c, ...) end
    end
    local ok = pcall(CompileRunGcc)
    vim.cmd = real
    assert(ok, 'CompileRunGcc on zsh must not raise')
    local ran_zsh = false
    for _, c in ipairs(calls) do
      if c:find('^terminal zsh ') then ran_zsh = true end
    end
    assert(ran_zsh, 'zsh :RunFile must run terminal zsh (commands seen: ' .. table.concat(calls, ',') .. ')')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(zshf)
  end

  -- :RunFile on a filetype with no branch must notify, not error or spawn a job.
  do
    local other = vim.fn.tempname() .. '.conf'
    vim.fn.writefile({ 'key=1' }, other)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(other))
    vim.bo.filetype = 'conf'
    local captured
    local notify = vim.notify
    vim.notify = function(msg) captured = msg end
    local ok = pcall(vim.cmd, 'RunFile')
    vim.notify = notify
    assert(ok, ':RunFile on an unsupported filetype must not raise')
    assert(type(captured) == 'string' and captured:find('No RunFile action', 1, true),
      ':RunFile must notify about an unsupported filetype (got ' .. tostring(captured) .. ')')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(other)
  end

  -- Show_documentation must open a help window in a vim filetype buffer.
  do
    vim.cmd('silent! enew')
    vim.bo.filetype = 'vim'
    -- '<cword>' must be a real help tag: ':help probe' would raise E149 for an
    -- unknown word and the assertion below would fail for the wrong reason.
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'autocmd' })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    local wins = #vim.api.nvim_list_wins()
    local ok = pcall(vim.cmd, 'call Show_documentation()')
    assert(ok, ':Show_documentation must not raise')
    assert(vim.bo.buftype == 'help' and #vim.api.nvim_list_wins() > wins,
      ':Show_documentation from a vim buffer must open a help window (buftype='
        .. vim.bo.buftype .. ', wins ' .. wins .. '->' .. #vim.api.nvim_list_wins() .. ')')
    pcall(vim.cmd, 'helpclose')
    vim.cmd('silent! bwipeout!')
  end

  -- Regression tests from the Lua-vs-Vimscript audit.
  assert(vim.fn.exists('*CompileRunGcc') == 1, 'CompileRunGcc VimL wrapper')
  assert(vim.fn.exists(':XTabInfo') == 0, 'retired XTabline commands must not be advertised')
  assert(vim.fn.exists('*Show_documentation') == 1, 'Show_documentation VimL wrapper')
  assert(vim.fn.exists('*StartifyEntryFormat') == 1, 'StartifyEntryFormat VimL wrapper')
  assert(vim.fn.exists('*which_key#register') == 1, 'which_key autoload registered')
  assert(vim.fn.exists(':WhichKey') == 2, ':WhichKey command')
  -- insert-mode C-n must be coc completion, not an escape mapping
  local cn = vim.fn.maparg('<C-n>', 'i', false, true).rhs
  assert(cn:match('coc#pum#visible') ~= nil, 'insert C-n should be coc completion')
  -- Coc's whitespace fallback must refresh after a non-whitespace character.
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'foo' })
  vim.api.nvim_win_set_cursor(0, { 1, 4 })
  assert(CocTab() == vim.fn['coc#refresh'](), 'CocTab should refresh after text')
  -- mode coverage of noremap-style maps
  assert(vim.fn.maparg('<M-1>', 'n', false, true).rhs == '1gt', 'M-1 normal')
  assert(vim.fn.maparg('<M-1>', 'v', false, true).rhs == '1gt', 'M-1 visual (master noremap)')
  -- `\p` is deliberately NOT mapped: master's `noremap \p :XTabInfo<CR>` pointed at
  -- vim-xtabline, which is not installed (`exists(':XTabInfo') == 0` on master too),
  -- so the key was dead there. Nothing guards it now.
  assert(vim.fn.maparg('z/', 'o', false, true).rhs == ':TComment<CR>', 'z/ operator (master noremap z/)')
  assert(vim.fn.maparg("'", 'o', false, true).rhs == '<Plug>(easymotion-bd-f)', 'easymotion operator')
  local space_s = vim.fn.maparg('<Space>', 's', false, true).rhs
  assert(space_s and space_s:find('WhichKeyVisual', 1, true) ~= nil, 'Space select mode opens which-key')

  -- coc navigation and completion-trigger maps (coc registers these globals from
  -- its own plugin file, so nothing here depends on the service being up).
  for _, pair in ipairs({ { 'gd', '<Plug>(coc-definition)' }, { 'gy', '<Plug>(coc-type-definition)' },
    { 'gi', '<Plug>(coc-implementation)' }, { 'gr', '<Plug>(coc-references)' } }) do
    assert(rhs('n', pair[1]) == pair[2],
      'normal ' .. pair[1] .. ' must map to ' .. pair[2] .. ' (got ' .. tostring(rhs('n', pair[1])) .. ')')
  end
  assert(rhs('i', '<S-Tab>') == 'v:lua.CocSTab()',
    'insert <S-Tab> must call CocSTab (got ' .. tostring(rhs('i', '<S-Tab>')) .. ')')
  assert(rhs('i', '<C-Space>') == 'v:lua.CocRefresh()',
    'insert <C-Space> must call CocRefresh (got ' .. tostring(rhs('i', '<C-Space>')) .. ')')
  -- Global insert/terminal window-navigation maps. A plugin's buffer-local map
  -- (auto-pairs' <C-h>) outranks the global one, so only the global entry is
  -- asserted here; its absence would leave Normal-mode-only nav.
  -- Neovim stores control keys upper-cased (<C-N>), so compare case-insensitively.
  local function same_map(a, b)
    return type(a) == 'string' and a:lower() == b:lower()
  end
  assert(same_map(global_rhs('i', '<C-h>'), '<C-\\><C-n><C-w>h'),
    'global insert <C-h> must leave insert and go to the h window (got ' .. tostring(global_rhs('i', '<C-h>')) .. ')')
  assert(same_map(global_rhs('i', '<C-l>'), '<C-\\><C-n><C-w>l'),
    'global insert <C-l> must leave insert and go to the l window (got ' .. tostring(global_rhs('i', '<C-l>')) .. ')')
  assert(same_map(global_rhs('t', '<C-n>'), '<C-\\><C-n>'),
    'global terminal <C-n> must leave terminal mode (got ' .. tostring(global_rhs('t', '<C-n>')) .. ')')

  -- BufReadPost restores the `"` mark. Exercised on the buffer directly: a
  -- `:edit!` round-trip re-reads the file and drops the mark before the autocmd
  -- can see it (measured), so the mark is set on a loaded buffer instead.
  do
    local f = vim.fn.tempname() .. '.txt'
    local lines = {}
    for i = 1, 100 do lines[i] = 'line ' .. i end
    vim.fn.writefile(lines, f)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(f))
    local buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_mark(buf, '"', 42, 0, {})
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_exec_autocmds('BufReadPost', { buffer = buf })
    assert(vim.fn.line('.') == 42,
      'BufReadPost must restore the cursor to the " mark line 42 (got ' .. vim.fn.line('.') .. ')')
    vim.cmd('silent! bwipeout! ' .. buf)
    vim.fn.delete(f)
  end

  -- visual range behavior (matches the original :move/:join!/:TComment mappings)
  local function visual_behavior(keys, lines)
    local tmp = vim.fn.tempname() .. '.tmp'
    vim.fn.writefile(lines, tmp)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(tmp))
    pcall(vim.cmd, 'silent! normal 3GVj' .. keys)
    local after = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    vim.fn.delete(tmp)
    return table.concat(after, '\n')
  end
  assert(visual_behavior('K', { '1', '2', '3', '4', '5' }) == '1\n3\n4\n2\n5', 'visual K moves block up')
  assert(visual_behavior('J', { '1', '2', '3', '4', '5' }) == '1\n2\n5\n3\n4', 'visual J moves block down')
  assert(visual_behavior('|', { '1', '2', '3', '4', '5' }) == '1\n2\n34\n5', 'visual | joins block')

  -- The user's original placeholder contract (unchanged by the audit): `zz`
  -- jumps to the next <++> marker, deletes it and leaves the cursor there;
  -- `,.` in Normal mode inserts a marker at the cursor; in Insert mode the
  -- `,.` abbreviation inserts one.
  assert(rhs('n', 'zz') == '<Esc>/<++><CR>:nohlsearch<CR>c4l',
    'zz must jump to the next <++> marker (got ' .. tostring(rhs('n', 'zz')) .. ')')
  assert(rhs('n', ',.') == '<Esc>a<++><Esc>',
    'normal ,. must insert a <++> marker (got ' .. tostring(rhs('n', ',.')) .. ')')
  do
    -- zz: the search finds the marker, `c4l` deletes it, cursor ends on it.
    local tmp = vim.fn.tempname() .. '.txt'
    vim.fn.writefile({ 'one', 'two', 'three <++> four', 'five' }, tmp)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(tmp))
    vim.api.nvim_win_set_cursor(0, { 1, 1 })
    vim.cmd('silent! messages clear')
    -- Plain feedkeys (no silent!): an error inside a mapping aborts the rest of
    -- the mapping, so `c4l` only runs when the search actually found a marker.
    local feed = vim.api.nvim_replace_termcodes('zz', true, false, true)
    vim.api.nvim_feedkeys(feed, 'tx', false)
    local jumped = vim.api.nvim_buf_get_lines(0, 2, 3, false)[1]
    assert(jumped == 'three  four', 'zz must delete the marker and leave the text: ' .. tostring(jumped))
    assert(#jumped == #'three <++> four' - 4, 'zz must delete exactly the 4 marker chars')
    assert(vim.fn.execute('messages'):find('E486', 1, true) == nil, 'a present marker must not raise E486')
    assert(vim.api.nvim_win_get_cursor(0)[1] == 3, 'zz must move the cursor to the marker line')
    -- `x` in feedkeys completes the pending change and executes the rest of the
    -- mapping; without it zz stops in Insert with `c4l` still awaiting text (a real
    -- TTY shows `-- INSERT --`). This assertion therefore describes the harness's
    -- post-condition, and the buffer checks above describe the mapping's effect.
    assert(vim.api.nvim_get_mode().mode == 'n', 'zz must stay in Normal mode')
    vim.cmd('silent! stopinsert')
    vim.cmd('silent! messages clear')

    -- No marker: the search raises E486, which aborts the mapping before `c4l`;
    -- that is expected, and the buffer must stay intact. Capture the message and
    -- clear the list afterwards so a passing run does not look like a failure.
    vim.fn.writefile({ 'one', 'two', 'three', 'five' }, tmp)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(tmp))
    vim.api.nvim_win_set_cursor(0, { 1, 1 })
    local before = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    vim.cmd('silent! messages clear')
    vim.api.nvim_feedkeys(feed, 'tx', false)
    local captured = vim.fn.execute('messages')
    vim.cmd('silent! messages clear')
    assert(vim.deep_equal(before, vim.api.nvim_buf_get_lines(0, 0, -1, false)),
      'zz without a marker must not modify the buffer')
    assert(captured:find('E486', 1, true) ~= nil, 'a missing marker must raise E486')
    vim.fn.delete(tmp)

    -- `,.` in Normal mode inserts a marker at the cursor and stays in Normal mode.
    local tmp2 = vim.fn.tempname() .. '.txt'
    vim.fn.writefile({ 'abcdef' }, tmp2)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(tmp2))
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(',.', true, false, true), 'tx', false)
    assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == 'a<++>bcdef',
      'normal ,. must insert a <++> marker at the cursor: ' .. vim.inspect(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1]))
    assert(vim.api.nvim_get_mode().mode == 'n' and vim.api.nvim_win_get_cursor(0)[2] == 4,
      'normal ,. must return to Normal mode after the marker')
    -- Insert-mode abbreviation still expands.
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('A,. ', true, false, true), 'tx', false)
    assert(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == 'a<++>bcdef<++> ',
      'insert-mode ,. abbreviation must insert a marker: ' .. vim.inspect(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1]))
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'tx', false)
    vim.cmd('silent! messages clear')
    vim.fn.delete(tmp2)
  end

  -- Visual indent descriptions must match the direction.
  assert(vim.fn.maparg('<', 'x', false, true).desc == 'Unindent and keep selection')
  assert(vim.fn.maparg('>', 'x', false, true).desc == 'Indent and keep selection')

  -- `<Bar>` join exists wherever master's `noremap <bar>` covered. `v` is the
  -- visual+select kind; spelling out x and s separately does not reproduce Select
  -- mode (measured in a TUI: `s`-only inserts the rhs and drops to Insert).
  for _, mode in ipairs({ 'n', 'o', 'v', 'x', 's' }) do
    local bar = vim.fn.maparg('<Bar>', mode, false, true).rhs
    assert(bar and bar:match('join!') ~= nil, '<Bar> join mapping in mode ' .. mode)
  end
  do
    local tmp = vim.fn.tempname() .. '.txt'
    vim.fn.writefile({ '1', '2', '3', '4', '5' }, tmp)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(tmp))
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('3G<Bar>', true, false, true), 'x', false)
    -- :join! joins without inserting a space, matching the visual mapping.
    local after = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    assert(#after == 4 and after[3] == '34', '<Bar> joins current line with the next: ' .. vim.inspect(after))
    vim.fn.delete(tmp)
  end

  -- Visual zt prefills the cmdline on purpose (original `vnoremap zt :Tabularize /`):
  -- the user types the delimiter and presses <CR>. No <CR>/delimiter in the rhs.
  local zt = vim.fn.maparg('zt', 'x', false, true).rhs
  assert(zt == ':Tabularize /', 'visual zt must prefill :Tabularize / (got ' .. tostring(zt) .. ')')
  assert(zt:find('<CR>', 1, true) == nil, 'visual zt must not auto-complete with <CR>')
  do
    local tmp = vim.fn.tempname() .. '.md'
    vim.fn.writefile({ '| a | b |', '| 1 | 22 |', '| 333 | 4 |' }, tmp)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(tmp))
    vim.bo.filetype = 'markdown'
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    local before = vim.api.nvim_buf_get_lines(0, 0, 3, false)
    local function feed(keys)
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), 'tx', false)
    end
    -- Command-line-mode mappings run with the pending cmdline live; feeding with
    -- the 'x' flag makes Lua observe the prefilled cmdline synchronously.
    local seen
    vim.keymap.set('c', '<F13>', function()
      seen = vim.fn.getcmdtype() .. vim.fn.getcmdline()
      return ''
    end, { expr = true, silent = true })
    feed('Vjzt<F13>')
    assert(seen and seen:find('Tabularize /', 1, true) ~= nil,
      'visual zt must prefill the cmdline with :Tabularize / (got ' .. tostring(seen) .. ')')
    feed('<Esc>')
    assert(vim.fn.getcmdtype() == '' and vim.fn.getcmdline() == '', '<Esc> must leave the cmdline clean')
    assert(vim.deep_equal(before, vim.api.nvim_buf_get_lines(0, 0, 3, false)), '<Esc> must not change the buffer')
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.cmd('silent! messages clear')
    feed('Vjzt')
    feed('<CR>')
    assert(vim.fn.getcmdtype() == '', 'visual zt + <CR> must close the cmdline')
    assert(vim.deep_equal(before, vim.api.nvim_buf_get_lines(0, 0, 3, false)),
      'empty pattern + <CR> must leave the selection unchanged')
    assert(vim.fn.execute('messages'):find('Unrecognized command', 1, true) == nil,
      'empty pattern + <CR> must be a silent no-op')
    pcall(vim.keymap.del, 'c', '<F13>')
    vim.fn.delete(tmp)
  end

  -- Bodies of the user commands that need no live service. `vim.cmd` and
  -- `vim.fn.CocActionAsync` are real functions and can be swapped for recorders,
  -- which turns "was this command registered" into "does it do anything".
  do
    local calls = {}
    local real_coc = vim.fn.CocActionAsync
    vim.fn.CocActionAsync = function(...) calls[#calls + 1] = { n = select('#', ...), ... } end
    local ok_format, ok_fold, ok_or = pcall(vim.cmd, 'Format'), pcall(vim.cmd, 'Fold'),
      pcall(vim.cmd, 'OR')
    vim.fn.CocActionAsync = real_coc
    assert(ok_format and ok_fold and ok_or, ':Format/:Fold/:OR must not raise')
    -- key = "<action>:<first arg or nil>" so a dropped argument is caught too.
    local as_set = {}
    for _, c in ipairs(calls) do as_set[tostring(c[1]) .. ':' .. tostring(c[2])] = true end
    assert(as_set['format'] or as_set['format:nil'], ':Format must call CocActionAsync format (got ' .. vim.inspect(calls) .. ')')
    assert(as_set['fold:nil'], ':Fold must call CocActionAsync fold (got ' .. vim.inspect(calls) .. ')')
    assert(as_set['runCommand:editor.action.organizeImport'],
      ':OR must call CocActionAsync runCommand (got ' .. vim.inspect(calls) .. ')')
  end

  -- Show_documentation: the help branch is covered earlier; the doHover branch
  -- (any non-vim/help filetype) must call CocActionAsync, not raise.
  do
    local calls = {}
    local real = vim.fn.CocActionAsync
    vim.fn.CocActionAsync = function(...) calls[#calls + 1] = { ... } end
    local ok = pcall(vim.cmd, 'call Show_documentation()')
    vim.fn.CocActionAsync = real
    assert(ok, ':Show_documentation must not raise outside a vim/help buffer')
    assert(type(calls[1]) == 'table' and calls[1][1] == 'doHover',
      ':Show_documentation must call CocActionAsync doHover (got ' .. vim.inspect(calls) .. ')')
  end

  -- CursorHold must refresh coc highlighting (its body was previously unrun).
  do
    local hits = 0
    local real = vim.fn.CocActionAsync
    vim.fn.CocActionAsync = function() hits = hits + 1 end
    vim.api.nvim_exec_autocmds('CursorHold', {})
    vim.fn.CocActionAsync = real
    assert(hits >= 1, 'CursorHold must call CocActionAsync highlight (calls: ' .. hits .. ')')
  end

  -- The removed plugins must leave no trace: no illuminate module, no groups.
  assert(pcall(require, 'illuminate') == false, 'vim-illuminate must not be installed')
  assert(vim.api.nvim_get_hl(0, { name = 'IlluminatedWordText', link = false }).undercurl == nil,
    'illuminate highlight groups must be gone')

  -- Dead config that must not come back: a dormant module targeting uninstalled
  -- plugins, globals for plugins that do not exist, and an eslint extension with
  -- no eslint binary and no bundled server.
  assert(pcall(require, 'config.dormant') == false, 'config.dormant must not exist')
  assert(vim.fn.filereadable(vim.fn.stdpath('config') .. '/lua/config/dormant.lua') == 0, 'dormant.lua must be deleted')
  assert(vim.g.werewolf_day_themes == nil and vim.g.werewolf_night_themes == nil,
    'werewolf globals must be gone')
  assert(vim.g.werewolf_day_start == nil and vim.g.werewolf_day_end == nil, 'werewolf globals must be gone')
  assert(vim.g.neoterm_autoscroll == nil, 'neoterm global must be gone')
  assert(not vim.tbl_contains(vim.g.coc_global_extensions, 'coc-eslint'), 'coc-eslint must not be declared')
  assert(#vim.g.coc_global_extensions == 17, 'coc_global_extensions must have 17 entries (18 with prettier installed)')

  -- Bookmark maps are config-authored <Plug> entries; nothing else checks them.
  for lhs, plug in pairs({ mm = '<Plug>BookmarkToggle', ma = '<Plug>BookmarkAnnotate',
    ml = '<Plug>BookmarkShowAll', mn = '<Plug>BookmarkNext', mp = '<Plug>BookmarkPrev',
    mC = '<Plug>BookmarkClear', mX = '<Plug>BookmarkClearAll' }) do
    assert(rhs('n', lhs) == plug,
      'bookmark map ' .. lhs .. ' must stay ' .. plug .. ' (got ' .. tostring(rhs('n', lhs)) .. ')')
  end

  -- which-key leaves must point at things that exist: gitgutter is deferred, so
  -- its <Plug> maps do not exist at startup and the leaves use the command shims.
  do
    local git = vim.g.which_key_map.g
    for key, command in pairs({ h = 'GitGutterPreviewHunk', j = 'GitGutterNextHunk', k = 'GitGutterPrevHunk',
      S = 'GitGutterStageHunk', u = 'GitGutterUndoHunk' }) do
      assert(git[key] and git[key][1] == ':' .. command, 'which-key g.' .. key .. ' must use :' .. command)
      assert(vim.fn.exists(':' .. command) == 2, ':' .. command .. ' must exist at startup')
    end
    -- coc-translator registers its <Plug> only after the extension activates,
    -- and markdown-preview's maps are buffer-local; both are documented and
    -- checked for the command shim instead.
    assert(vim.g.which_key_map.a.s[1] == '<Plug>(coc-translator-p)', 'a.s uses the coc-translator <Plug>')
    assert(vim.fn.exists(':MarkdownPreview') == 2, ':MarkdownPreview must exist at startup')
  end

  -- startify is configured purely through globals; a wiped lists/bookmarks table
  -- silently produces an empty start page, which no command-existence check sees.
  do
    local types = {}
    for _, entry in ipairs(vim.g.startify_lists) do types[#types + 1] = entry.type end
    assert(table.concat(types, ',') == 'files,dir,sessions,bookmarks',
      'startify_lists must be files,dir,sessions,bookmarks (got ' .. table.concat(types, ',') .. ')')
    assert(#vim.g.startify_bookmarks == 3, '#startify_bookmarks must be 3 (got '
      .. tostring(#vim.g.startify_bookmarks) .. ')')
    assert(vim.g.startify_session_autoload == 1 and vim.g.startify_session_persistence == 1,
      'startify session autoload/persistence must be enabled')
    assert(type(vim.g.startify_custom_header) == 'table' and #vim.g.startify_custom_header >= 4,
      'startify_custom_header must keep its block header')
  end

  -- The fzf command bodies are never executed by the existence tests; spy the
  -- two autoload entry points instead of opening the picker UI.
  do
    local calls = {}
    local preview_calls = {}
    local real_files, real_grep, real_preview = vim.fn['fzf#vim#files'], vim.fn['fzf#vim#grep'], vim.fn['fzf#vim#with_preview']
    vim.fn['fzf#vim#files'] = function(arg) calls[#calls + 1] = { kind = 'files', arg = arg } end
    vim.fn['fzf#vim#grep'] = function(cmd) calls[#calls + 1] = { kind = 'grep', cmd = cmd } end
    vim.fn['fzf#vim#with_preview'] = function(...)
      preview_calls[#preview_calls + 1] = { n = select('#', ...), ... }
      return real_preview(...)
    end
    local ok_files, ok_rg, ok_rg_upper = pcall(vim.cmd, 'Files'), pcall(vim.cmd, 'Rg foo'),
      pcall(vim.cmd, 'RG bar')
    -- :GGrep happy path needs a real work tree; build a throwaway one.
    local repo = vim.fn.tempname()
    vim.fn.mkdir(repo, 'p')
    vim.fn.writefile({ 'needle here' }, repo .. '/a.txt')
    vim.fn.system({ 'git', '-C', repo, 'init', '-q' })
    vim.fn.system({ 'git', '-C', repo, 'add', 'a.txt' })
    vim.fn.system({ 'git', '-C', repo, '-c', 'user.email=t@t', '-c', 'user.name=t', 'commit', '-qm', 'x' })
    local cwd = vim.fn.getcwd()
    vim.cmd('cd ' .. vim.fn.fnameescape(repo))
    local ok_ggrep = pcall(vim.cmd, 'GGrep needle')
    vim.cmd('cd ' .. vim.fn.fnameescape(cwd))
    vim.fn['fzf#vim#files'], vim.fn['fzf#vim#grep'], vim.fn['fzf#vim#with_preview'] = real_files, real_grep, real_preview
    vim.fn.delete(repo, 'rf')
    assert(ok_files and ok_rg and ok_rg_upper and ok_ggrep,
      ':Files/:Rg/:RG/:GGrep must not raise')
    assert(calls[1] and calls[1].kind == 'files', ':Files must call fzf#vim#files (got ' .. vim.inspect(calls) .. ')')
    assert(calls[2] and calls[2].cmd and calls[2].cmd:find('rg --column', 1, true),
      ':Rg must call fzf#vim#grep with an rg command (got ' .. vim.inspect(calls) .. ')')
    assert(preview_calls[2] and preview_calls[2].n == 3 and preview_calls[2][2] == 'right:50%' and preview_calls[2][3] == '?',
      ':Rg must forward all 3 args (including "?" toggle key) to fzf#vim#with_preview (got ' .. vim.inspect(preview_calls[2]) .. ')')
    -- :RG passes the live-filter spec through fzf#vim#with_preview, so the
    -- recorded command is still the initial rg command.
    assert(calls[3] and calls[3].cmd and calls[3].cmd:find('rg --column', 1, true),
      ':RG must call fzf#vim#grep with an rg command (got ' .. vim.inspect(calls) .. ')')
    assert(calls[4] and calls[4].cmd and calls[4].cmd:find('git grep --line-number', 1, true),
      ':GGrep inside a repo must run git grep (got ' .. vim.inspect(calls) .. ')')
  end

  -- :GGrep must bail out (notify, no error) outside a git work tree.
  do
    local cwd = vim.fn.getcwd()
    local notified
    local notify = vim.notify
    vim.notify = function(msg, level) notified = { msg, level } end
    local ok
    vim.cmd('cd /tmp')
    ok = pcall(vim.cmd, 'GGrep somepattern')
    vim.cmd('cd ' .. vim.fn.fnameescape(cwd))
    vim.notify = notify
    assert(ok, ':GGrep outside a repo must not raise')
    assert(notified and notified[1]:find('not inside a git work tree', 1, true), ':GGrep outside a repo must notify')
    assert(notified[2] == vim.log.levels.WARN, ':GGrep warns')
  end

  -- gpt.nvim must stay unloaded at startup (loaded lazily on first key press).
  assert(package.loaded.gpt == nil, 'gpt module must stay unloaded at startup')
  assert(vim.g.gpt_api_key == nil, 'gpt_api_key must not be set eagerly at startup')

  -- (1) No surprise bare printable Normal-mode map. This repo's history has two
  -- regressions of exactly this class: e3f8736 deliberately did NOT remap J/K/S/
  -- <C-r>, and a later sweep added n <C-f> and n s without any test noticing.
  -- Every lhs below is intentional; anything else is a shortcut change.
  do
    local expected = {
      [' '] = true, ['-'] = true, ['%'] = true, ['&'] = true, ["'"] = true,
      [';'] = true, ['B'] = true, ['H'] = true, ['J'] = true, ['K'] = true,
      ['L'] = true, ['N'] = true, ['Q'] = true, ['S'] = true, ['U'] = true,
      ['W'] = true, ['Y'] = true, ['`'] = true, ['j'] = true, ['k'] = true,
      ['n'] = true, ['s'] = true, ['|'] = true,
    }
    -- Single control keys shadow stock motions just as a printable does
    -- (<C-f> page-forward, <C-d> scroll, <C-o>/<C-i> jumps). Whitelist the
    -- ones this config maps on purpose.
    local expected_ctrl = {
      ['<C-A>'] = true, ['<C-C>'] = true, ['<C-H>'] = true, ['<C-J>'] = true,
      ['<C-K>'] = true, ['<C-L>'] = true, ['<C-N>'] = true, ['<C-Q>'] = true,
      ['<C-R>'] = true, ['<C-S>'] = true, ['<C-X>'] = true,
    }
    local unexpected = {}
    for _, m in ipairs(vim.api.nvim_get_keymap('n')) do
      local lhs = m.lhs
      local bare_printable = #lhs == 1 and not lhs:find('<', 1, true)
      local single_ctrl = lhs:find('^<C%-.>$') ~= nil
      if bare_printable and not expected[lhs] then
        unexpected[#unexpected + 1] = lhs .. '=' .. (m.rhs or '')
      elseif single_ctrl and not expected_ctrl[lhs] then
        unexpected[#unexpected + 1] = lhs .. '=' .. (m.rhs or '')
      end
    end
    assert(#unexpected == 0,
      'unexpected bare Normal-mode map(s): ' .. table.concat(unexpected, ', ') ..
        ' -- add to the table above if this shortcut change is intended')
    -- Presence alone does not prove the shortcut still works: a whitelisted key
    -- can be repointed at a dead command or lose its rhs entirely (both shipped
    -- in this repo's history). Validate the target of every whitelisted map
    -- instead of hard-coding rhs strings.
    local dead = {}
    local function target_problem(m)
      local s = m.rhs or ''
      if s == '' then
        return m.callback and nil or 'empty rhs and no callback'
      end
      local plug = s:match('(<Plug>%b())') or s:match('(<Plug>[%w_%-%.]+)')
      if plug then
        if vim.fn.maparg(plug, 'n') ~= '' or vim.fn.maparg(plug, 'x') ~= '' then return nil end
        return 'dead <Plug> target ' .. plug
      end
      -- Plain key sequences (5b, gj, nzzzv, <C-W>h) carry no target to check;
      -- only <Cmd> and :cmd forms are validated here. (Lua patterns have no
      -- `?` operator, so the leading <C-U> is stripped by hand.)
      local body
      if s:sub(1, 5) == '<Cmd>' then
        body = s:sub(6)
      elseif s:sub(1, 1) == ':' then
        body = s:sub(2)
      else
        return nil
      end
      body = body:gsub('^%s*<C%-U>%s*', ''):gsub('^%s*', ''):match('^[^<]*') or ''
      local fn = body:match('^call%s+([%w#_%.]+)')
      if fn then
        if vim.fn.exists('*' .. fn) == 1 then return nil end
        return 'dead function ' .. fn
      end
      local word = body:match('^([^ ]+)')
      if not word then return nil end
      word = word:gsub('[!?/]', '')
      if word:match('^&') then
        -- `cond and nil or x` always yields x in Lua, so branch explicitly.
        if vim.fn.exists(':&') >= 1 then return nil end
        return 'unresolved & form ' .. body
      end
      if word == '' or vim.fn.exists(':' .. word) >= 1 then return nil end
      return 'dead command :' .. word
    end
    for _, m in ipairs(vim.api.nvim_get_keymap('n')) do
      local lhs = m.lhs
      if expected[lhs] or expected_ctrl[lhs] then
        local problem = target_problem(m)
        if problem then dead[#dead + 1] = lhs .. ' -> ' .. problem .. ' (rhs ' .. tostring(m.rhs) .. ')' end
      end
    end
    assert(#dead == 0,
      'whitelisted Normal-mode map(s) point at nothing: ' .. table.concat(dead, '; '))
  end

  -- (2) A .py buffer must still be syntax-highlighted as python. Guards the
  -- class of drift that d06b771/24b9226 introduced (dead config silently
  -- turning highlighting off) and the polyglot language bundles.
  do
    local f = vim.fn.tempname() .. '.py'
    vim.fn.writefile({ 'import os', 'def f(x):', '    return x + 1' }, f)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(f))
    assert(vim.bo.filetype == 'python', 'the .py fixture must be detected as python')
    assert(vim.b.current_syntax == 'python',
      'a .py buffer must keep python syntax (got ' .. tostring(vim.b.current_syntax) .. ')')
    assert(vim.fn.hlexists('pythonBuiltinObj') == 1, 'python syntax groups must be defined')
    vim.cmd('silent! bwipeout! ' .. vim.fn.bufnr(f))
    vim.fn.delete(f)
  end

  -- (3) Every leaf in the which-key tree must resolve, or be listed here with the
  -- reason. e3f8736 shipped \h -> E492 by trimming a plugin's on= list without
  -- updating its <Plug> leaf; the suite only checked commands, so a leaf could
  -- point at any nonexistent command (or vanish entirely) unnoticed.
  do
    local expected_lazy = {
      -- resolved by coc once its service starts (measured: appears ~1-3 s in)
      ['as'] = '<Plug>(coc-translator-p)',
      -- only defined inside a markdown buffer (markdown-preview is ft-lazy)
      ['am'] = '<Plug>MarkdownPreviewToggle',
    }
    -- These two point at real files that legitimately may not exist on another
    -- machine (they are the owner's dotfiles, not this repo's).
    local allow_missing_file = {
      ['/home/youshyee/.config/i3/config'] = true,
      ['/home/youshyee/.config/zsh/zshrc'] = true,
    }
    local missing = {}
    -- nil = resolves. Any string = why it does not.
    local function why(cmd)
      if cmd:find('<Plug>', 1, true) then
        if vim.fn.maparg(cmd, 'n') ~= '' or vim.fn.maparg(cmd, 'x') ~= '' then return nil end
        return 'unresolved ' .. cmd
      end
      if cmd:sub(1, 1) ~= ':' then
        -- Window commands name a <C-W> key, ex-commands name themselves.
        if cmd:match('^<C%-W>') then return nil end
        if vim.fn.exists(':' .. cmd) >= 1 then return nil end
        if vim.fn.maparg(cmd, 'n') ~= '' or vim.fn.maparg(cmd, 'x') ~= '' then return nil end
        return 'bare key sequence ' .. cmd .. ' is neither a command nor a map'
      end
      local body = cmd:sub(2)
      local fn = body:match('^call%s+([%w#_%.]+)')
      if fn then
        if vim.fn.exists('*' .. fn) == 1 then return nil end
        return 'call ' .. fn .. ' is not defined'
      end
      local word = body:match('^([%w!%?/%-]+)')
      if not word then return 'unparsed leaf body ' .. body end
      if word:match('^&') then
        -- `:&&` repeats the last :substitute; only `:&` is a real command name.
        -- `cond and nil or x` always yields x in Lua, so branch explicitly.
        if vim.fn.exists(':&') >= 1 then return nil end
        return 'unresolved & form ' .. body
      end
      local base = word:gsub('[!?]$', ''):gsub('/$', '')
      if base == 'e' then
        local target = body:match('^e%s+(.+)$')
        if target and (allow_missing_file[target] or vim.fn.filereadable(target) == 1) then return nil end
        return ':e target is not readable: ' .. tostring(target)
      end
      -- >= 1 allows abbreviations such as `:vert` and `:windo`.
      if vim.fn.exists(':' .. base) >= 1 then return nil end
      return 'command :' .. base .. ' does not exist'
    end
    local leaves = {}
    local function walk(t, path)
      for k, v in pairs(t) do
        if type(v) == 'table' then
          if v.name then
            walk(v, path .. k)
          elseif v[1] then
            leaves[#leaves + 1] = { path = path .. k, cmd = tostring(v[1]) }
          else
            missing[#missing + 1] = path .. k .. ' is a malformed leaf (no name, no rhs)'
          end
        end
      end
    end
    walk(vim.g.which_key_map, '')
    for _, leaf in ipairs(leaves) do
      local reason = why(leaf.cmd)
      if reason and expected_lazy[leaf.path] ~= leaf.cmd then
        missing[#missing + 1] = leaf.path .. '->' .. leaf.cmd .. ' (' .. reason .. ')'
      end
    end
    -- Leaf counts, so silent deletion fails even when every survivor resolves.
    -- Read from lua/config/whichkey.lua today: T +terminal 8, a +actions 10,
    -- g +git 22, j +lsp 19, s +search 18, w +window 8.
    local expected_counts = { T = 8, a = 10, g = 22, j = 19, s = 18, w = 8 }
    local function count(t)
      local n = 0
      for _, v in pairs(t) do
        if type(v) == 'table' then n = n + (v.name and count(v) or 1) end
      end
      return n
    end
    local got = {}
    for group, want in pairs(expected_counts) do
      got[group] = count(vim.g.which_key_map[group] or {})
      assert(got[group] == want,
        'which-key group ' .. group .. ' must keep ' .. want .. ' leaves (got ' .. got[group] .. ')')
    end
    assert(vim.g.which_key_map.g.B[1] == ':CocCommand git.browserOpen',
      'which-key g.B must use coc-git browserOpen')
    assert(#leaves == 103, 'which-key tree must keep 103 leaves (got ' .. #leaves .. ')')
    assert(#missing == 0,
      'which-key leaf(s) resolve to nothing: ' .. table.concat(missing, ', ') ..
        ' -- add to expected_lazy with the reason if that plugin is intentionally lazy')
  end

  -- (4) Behaviour probes that must run AFTER the startup-state guards above.
  -- Hunk commands load vim-repeat's autoload, which installs global `.`/`u`
  -- maps, so doing this earlier would make the bare-map guard report them as
  -- unexpected.
  do
    -- One GitGutterPreviewHunk call on a modified line must open the floating
    -- preview with the added line. With vim-gitgutter deferred this needed two
    -- presses (the shim loads the plugin, then hunk#preview bails out because the
    -- buffer's repo path is still the async placeholder); fixed by loading the
    -- plugin eagerly in e474be7. One call is the contract.
    local repo = vim.fn.tempname()
    vim.fn.mkdir(repo, 'p')
    vim.fn.writefile({ 'line one', 'line two' }, repo .. '/a.txt')
    vim.fn.system({ 'git', '-C', repo, 'init', '-q' })
    vim.fn.system({ 'git', '-C', repo, 'add', 'a.txt' })
    vim.fn.system({ 'git', '-C', repo, '-c', 'user.email=t@t', '-c', 'user.name=t', 'commit', '-qm', 'x' })
    local cwd = vim.fn.getcwd()
    local wins_before = #vim.api.nvim_list_wins()
    vim.cmd('cd ' .. vim.fn.fnameescape(repo))
    vim.cmd('silent! edit ' .. vim.fn.fnameescape(repo .. '/a.txt'))
    vim.api.nvim_buf_set_lines(0, -1, -1, false, { 'line three' })
    vim.cmd('silent write')
    vim.api.nvim_win_set_cursor(0, { 3, 0 })
    -- A headless run has no event loop between "commands", so the plugin's own
    -- asynchronous repo-path probe never completes; `vim.wait` would let
    -- coc/Copilot timers start a language server and print noise into stdout.
    -- Resolve the path the way the plugin's BufEnter handler would, synchronously,
    -- then assert that ONE hunk command is enough from there on. (The timing half
    -- of the defect — first press before the path resolves — is TUI-only; the
    -- eagerness assertions above are what make it impossible.)
    vim.cmd('let g:gitgutter_async = 0')
    vim.fn['gitgutter#utility#set_repo_path'](vim.fn.bufnr(''), function() end)
    -- One synchronous compute, exactly what the plugin would have done on idle.
    vim.fn['gitgutter#process_buffer'](vim.fn.bufnr(''), 1)
    vim.cmd('let g:gitgutter_async = 1')
    assert(vim.b.gitgutter and vim.b.gitgutter.hunks and #vim.b.gitgutter.hunks > 0,
      'the fixture must produce a hunk (gitgutter=' .. vim.inspect(vim.b.gitgutter) .. ')')
    vim.v.errmsg = ''
    local ok_preview = pcall(vim.cmd, 'GitGutterPreviewHunk')
    local preview_errmsg = vim.v.errmsg
    local preview
    for _, w in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(w).relative ~= '' then
        preview = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(w), 0, -1, false)
      end
    end
    assert(ok_preview and preview_errmsg == '',
      'one GitGutterPreviewHunk call must not raise (errmsg: ' .. preview_errmsg .. ')')
    assert(#vim.api.nvim_list_wins() == wins_before + 1,
      'one GitGutterPreviewHunk call must open one floating preview window (windows '
        .. wins_before .. ' -> ' .. #vim.api.nvim_list_wins() .. ')')
    assert(preview and table.concat(preview, '\n'):find('+line three', 1, true) ~= nil,
      'the preview must show the added hunk line (got ' .. vim.inspect(preview) .. ')')
    vim.cmd('silent! pclose')
    vim.cmd('silent! bwipeout! ' .. vim.fn.bufnr(repo .. '/a.txt'))
    vim.cmd('cd ' .. vim.fn.fnameescape(cwd))
    vim.fn.delete(repo, 'rf')
  end
  do
    -- :TableModeToggle must leave v:errmsg clean, on and off. Deferring the
    -- plugin made vim-plug replay BufRead on load, which runs Neovim's own
    -- markdown b:undo_ftplugin and leaves E31 behind (fixed in e474be7).
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { '| a | b |' })
    vim.api.nvim_set_current_buf(buf)
    vim.bo[buf].filetype = 'markdown'
    vim.api.nvim_exec_autocmds('FileType', { buffer = buf })
    -- table-mode echoes "Table Mode Enabled/Disabled"; a test run must not.
    local verbose = vim.g.table_mode_verbose
    vim.g.table_mode_verbose = 0
    vim.v.errmsg = ''
    local ok_toggle = pcall(vim.cmd, 'TableModeToggle')
    assert(ok_toggle and vim.b.table_mode_active == 1,
      ':TableModeToggle must enable table mode (active=' .. tostring(vim.b.table_mode_active) .. ')')
    assert(vim.v.errmsg == '', ':TableModeToggle must leave v:errmsg empty, got: ' .. vim.v.errmsg)
    vim.v.errmsg = ''
    pcall(vim.cmd, 'TableModeToggle')
    assert(vim.b.table_mode_active == 0, ':TableModeToggle must toggle back off')
    assert(vim.v.errmsg == '', ':TableModeToggle off must leave v:errmsg empty, got: ' .. vim.v.errmsg)
    vim.g.table_mode_verbose = verbose
    vim.cmd('silent! bwipeout! ' .. buf)
  end
  -- Copilot is copilot.lua: ghost text comes from its own LSP client, so there
  -- is no <M-CR> shim to break and no VimEnter hook that must fire. Pin the
  -- configuration that actually makes suggestions appear.
  do
    local copilot_config = require('copilot.config')
    assert(require('copilot').setup_done == true, 'copilot.lua setup must run at startup')
    assert(copilot_config.suggestion.enabled == true, 'copilot suggestions must stay enabled')
    assert(copilot_config.suggestion.auto_trigger == true,
      'suggestion.auto_trigger must stay on: it is what makes ghost text appear without a keypress')
    assert(copilot_config.suggestion.keymap.accept == '<M-CR>', 'accept must stay <M-CR>')
    assert(copilot_config.filetypes.markdown == false and copilot_config.filetypes.tex == false,
      'prose filetypes stay opted out')
    assert(copilot_config.panel.enabled == false, 'panel stays disabled so <M-CR> means accept only')
    assert(vim.g.loaded_copilot == nil, 'github/copilot.vim must not be loaded anymore')
  end

  -- (5) Performance & modern Neovim 0.12 improvements.
  do
    assert(vim.g.loaded_netrw == 1 and vim.g.loaded_netrwPlugin == 1, 'netrw must stay disabled')
    assert(type(vim.g.polyglot_disabled) == 'table'
        and vim.tbl_contains(vim.g.polyglot_disabled, 'autoindent')
        and vim.tbl_contains(vim.g.polyglot_disabled, 'sensible')
        and vim.tbl_contains(vim.g.polyglot_disabled, 'ftdetect'),
      'polyglot must disable autoindent/sensible/ftdetect')
    assert(#vim.api.nvim_get_autocmds({ event = 'BufRead' }) < 500,
      'BufRead autocmds must stay trimmed (<500), got ' .. #vim.api.nvim_get_autocmds({ event = 'BufRead' }))
    assert(vim.o.synmaxcol == 300 and vim.o.smoothscroll == true and vim.o.splitkeep == 'screen',
      'modern editor options must be set')
    assert(rhs('n', '\\f') == '<Cmd>Autoformat<CR>', 'restored \\f -> :Autoformat map')

    -- Pure-Lua indent detection: 2-space Python (overrides ftplugin/python.vim),
    -- 4-space Lua (overrides global sw=2), hard tabs, and .editorconfig precedence.
    local py2 = vim.fn.tempname() .. '_2sp.py'
    vim.fn.writefile({ 'def foo():', '  x = 1', '  if x:', '    return x', '  return 0' }, py2)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(py2))
    assert(vim.bo.expandtab == true and vim.bo.shiftwidth == 2 and vim.bo.tabstop == 2,
      'indent detector must detect 2-space python (got et=' .. tostring(vim.bo.expandtab) .. ' sw=' .. vim.bo.shiftwidth .. ')')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(py2)

    local lua4 = vim.fn.tempname() .. '_4sp.lua'
    vim.fn.writefile({ 'local function f()', '    local x = 1', '    if x then', '        return x', '    end', 'end' }, lua4)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(lua4))
    assert(vim.bo.expandtab == true and vim.bo.shiftwidth == 4 and vim.bo.tabstop == 4,
      'indent detector must detect 4-space lua (got et=' .. tostring(vim.bo.expandtab) .. ' sw=' .. vim.bo.shiftwidth .. ')')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(lua4)

    local tabf = vim.fn.tempname() .. '_tabs.py'
    vim.fn.writefile({ 'def main():', '\ta = 1', '\tif a:', '\t\treturn 0' }, tabf)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(tabf))
    assert(vim.bo.expandtab == false, 'indent detector must detect hard tabs in python')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(tabf)

    local ec_dir = vim.fn.tempname() .. '_ec'
    vim.fn.mkdir(ec_dir, 'p')
    vim.fn.writefile({ 'root = true', '[*.lua]', 'indent_style = space', 'indent_size = 3' }, ec_dir .. '/.editorconfig')
    local ec_lua = ec_dir .. '/test.lua'
    vim.fn.writefile({ 'local function f()', '    return 1', 'end' }, ec_lua)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(ec_lua))
    assert(vim.bo.expandtab == true and vim.bo.shiftwidth == 3,
      '.editorconfig must win over indent.lua (got et=' .. tostring(vim.bo.expandtab) .. ' sw=' .. vim.bo.shiftwidth .. ')')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(ec_dir, 'rf')

    -- FileExplorer augroup must exist for ranger.vim, and closetag regions must cover TSX/JSX.
    assert(vim.fn.exists('#FileExplorer') == 1, 'FileExplorer augroup must exist for ranger.vim')
    vim.v.errmsg = ''
    vim.cmd('silent! autocmd! FileExplorer')
    assert(vim.v.errmsg == '', 'clearing FileExplorer augroup must leave v:errmsg clean (got ' .. vim.v.errmsg .. ')')
    assert(vim.g.closetag_regions.typescriptreact ~= nil and vim.g.closetag_regions.javascriptreact ~= nil,
      'closetag_regions must include typescriptreact and javascriptreact')

    -- BufReadPost must skip cursor restoration on gitcommit buffers.
    local gc_dir = vim.fn.tempname() .. '_gc'
    vim.fn.mkdir(gc_dir, 'p')
    local gc_file = gc_dir .. '/COMMIT_EDITMSG'
    vim.fn.writefile({ 'first line', '', '# Please enter commit message', 'line 4' }, gc_file)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(gc_file))
    local gc_buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_mark(gc_buf, '"', 4, 0, {})
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_exec_autocmds('BufReadPost', { buffer = gc_buf })
    assert(vim.fn.line('.') == 1,
      'BufReadPost must keep cursor at line 1 on gitcommit (got ' .. vim.fn.line('.') .. ')')
    vim.cmd('silent! bwipeout! ' .. gc_buf)
    vim.fn.delete(gc_dir, 'rf')

    -- Auto-mkdir on save + batched whitespace trim.
    local nested_dir = vim.fn.tempname() .. '_dir'
    local nested_file = nested_dir .. '/sub/file.txt'
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(nested_file))
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'clean', 'trailing   ', 'mid', 'also trailing\t ' })
    vim.cmd('silent write')
    assert(vim.fn.filereadable(nested_file) == 1, 'BufWritePre must auto-create parent directories')
    assert(vim.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { 'clean', 'trailing', 'mid', 'also trailing' }),
      'BufWritePre must trim trailing whitespace cleanly')
    vim.cmd('silent! bwipeout! ' .. vim.api.nvim_get_current_buf())
    vim.fn.delete(nested_dir, 'rf')

    -- :BufDelete must preserve split windows.
    local b1 = vim.api.nvim_create_buf(true, false)
    local b2 = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_set_current_buf(b1)
    vim.cmd('vsplit')
    vim.api.nvim_set_current_buf(b2)
    local wins_before = #vim.api.nvim_list_wins()
    vim.cmd('BufDelete')
    assert(#vim.api.nvim_list_wins() == wins_before, ':BufDelete must keep split windows open')
    assert(not vim.api.nvim_buf_is_valid(b2), ':BufDelete must delete the target buffer')
    vim.cmd('silent! only')
    pcall(vim.api.nvim_buf_delete, b1, { force = true })

    -- BigFile guard (> 10,000 lines) disables heavy features and restores window fold options afterward.
    local huge = vim.fn.tempname() .. '_huge.py'
    local small = vim.fn.tempname() .. '_small.py'
    local hlines = {}
    for i = 1, 10050 do hlines[i] = 'x = ' .. i end
    vim.fn.writefile(hlines, huge)
    vim.fn.writefile({ 'def f():', '    return 1' }, small)
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(huge))
    assert(vim.b.large_file == true, 'large_file flag must be set >10k lines')
    assert(vim.bo.swapfile == false and vim.bo.undofile == false, 'swapfile/undofile off on large files')
    assert(vim.b.coc_enabled == 0 and vim.b.rainbow_active == 0 and vim.wo.cursorline == false,
      'coc/rainbow/cursorline must be off on large files')
    assert(vim.wo.foldmethod == 'manual' and vim.wo.foldenable == false,
      'foldmethod/foldenable must be disabled on large files')
    vim.cmd('silent! edit! ' .. vim.fn.fnameescape(small))
    assert(vim.wo.foldmethod == 'indent' and vim.wo.foldenable == true and vim.wo.cursorline == true,
      'window-local foldmethod/foldenable/cursorline must restore for normal buffers (got fm='
        .. vim.wo.foldmethod .. ' fe=' .. tostring(vim.wo.foldenable) .. ' cl=' .. tostring(vim.wo.cursorline) .. ')')
    vim.cmd('silent! bwipeout! ' .. vim.fn.bufnr(huge))
    vim.cmd('silent! bwipeout! ' .. vim.fn.bufnr(small))
    vim.fn.delete(huge)
    vim.fn.delete(small)
  end

  -- gpt.nvim (pi CLI backend) end-to-end tests with a mock `pi` executable.
  -- Runs after the startup lazy-load assertion above so package.loaded.gpt == nil was verified first.
  do
    local tmp_dir = vim.fn.tempname()
    vim.fn.mkdir(tmp_dir, 'p')
    local mock_pi = tmp_dir .. '/pi'
    local spec_path = tmp_dir .. '/spec.json'
    local call_path = tmp_dir .. '/last_call.json'

    local py_script = {
      '#!/usr/bin/env python3',
      'import json, os, sys, time',
      string.format('SPEC = %q', spec_path),
      string.format('CALL = %q', call_path),
      'stdin_data = sys.stdin.read()',
      'with open(CALL, "w", encoding="utf-8") as f:',
      '    json.dump({"argv": sys.argv[1:], "stdin": stdin_data}, f)',
      'with open(SPEC, "r", encoding="utf-8") as f:',
      '    spec = json.load(f)',
      'if spec.get("sleep"):',
      '    time.sleep(spec["sleep"])',
      'if spec.get("stderr"):',
      '    sys.stderr.write(spec["stderr"])',
      '    sys.stderr.flush()',
      'for item in spec.get("chunks", []):',
      '    if item.get("delay"):',
      '        time.sleep(item["delay"])',
      '    sys.stdout.write(item["data"])',
      '    sys.stdout.flush()',
      'sys.exit(spec.get("exit_code", 0))',
    }
    vim.fn.writefile(py_script, mock_pi)
    vim.fn.setfperm(mock_pi, 'rwxr-xr-x')

    local function write_spec(spec)
      vim.fn.writefile({ vim.json.encode(spec) }, spec_path)
    end
    local function read_call()
      return vim.json.decode(table.concat(vim.fn.readfile(call_path), '\n'))
    end
    local function json_ev(tbl)
      return vim.json.encode(tbl) .. '\n'
    end

    local gpt = require('gpt')
    local gpt_src = debug.getinfo(gpt.setup, 'S').source
    assert(gpt_src:sub(-#('/lua/gpt.lua')) == '/lua/gpt.lua' and not gpt_src:find('/plugged/', 1, true),
      'gpt module must load from vendored lua/gpt.lua, got: ' .. tostring(gpt_src))
    local user_cfg = require('config.gpt').config
    local ns = vim.api.nvim_create_namespace('gpt_nvim')

    local test_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(test_buf)
    vim.bo[test_buf].modifiable = true

    local saved_v = vim.fn.getreg('v')
    local saved_unnamed = vim.fn.getreg('"')
    local orig_notify = vim.notify

    local function run_gpt_tests()
      -- 1) setup() list override (`default_args = {}` clears defaults) & stdin delivery for `@` input.
      gpt.setup({
        cmd = mock_pi,
        default_args = {},
        extra_args = { '--model', 'test-model' },
      })
      assert(#gpt.get_config().default_args == 0, 'setup must clear default_args when passed {}')
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'ok' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = { { type = 'text', text = 'ok' } } } }) },
        },
      })
      local got_chunks = {}
      local exited = false
      local job = gpt.run('@README.md -flag', {
        system_prompt = 'sys prompt',
        on_chunk = function(c) got_chunks[#got_chunks + 1] = c end,
        on_exit = function(code) assert(code == 0); exited = true end,
      })
      assert(job and job > 0, 'gpt.run must start mock pi job')
      assert(vim.wait(3000, function() return exited and not gpt.is_running() end, 20), 'gpt.run must finish')
      assert(table.concat(got_chunks) == 'ok', 'gpt.run must emit text_delta')
      local call1 = read_call()
      assert(call1.stdin == '@README.md -flag', 'user input must arrive verbatim over stdin')
      assert(vim.deep_equal(call1.argv, { '--model', 'test-model', '--mode', 'json', '--system-prompt', 'sys prompt', '-p' }),
        'argv mismatch: ' .. vim.inspect(call1.argv))

      -- 2) Visual refine() (linewise V with following line; ignores thinking_delta; preserves registers; 2-line offset).
      gpt.setup(vim.tbl_extend('force', vim.deepcopy(user_cfg), { cmd = mock_pi }))
      vim.fn.setreg('v', 'keep-v')
      vim.fn.setreg('"', 'keep-unnamed')
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, {
        'header line',
        'bad sentence one',
        'bad sentence two',
        'footer line',
      })
      local line1 = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'thinking_delta', delta = 'internal reasoning' } })
      local line2 = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = '\n\nRefined one.\n' } })
      local line3 = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'Refined two.\n\n' } })
      local line4 = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } })
      local split_at = math.floor(#line2 / 2)
      write_spec({
        chunks = {
          { data = line1 },
          { data = line2:sub(1, split_at) },
          { data = line2:sub(split_at + 1), delay = 0.02 },
          { data = line3 },
          { data = line4 },
        },
      })
      vim.api.nvim_win_set_cursor(0, { 2, 0 })
      vim.cmd('normal! Vj')
      gpt.refine()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'refine V must finish')
      assert(vim.deep_equal(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false), {
        'header line',
        'bad sentence one',
        'bad sentence two',
        '',
        'Refined one.',
        'Refined two.',
        'footer line',
      }), 'refine V buffer mismatch: ' .. vim.inspect(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)))
      assert(vim.fn.getreg('v') == 'keep-v' and vim.fn.getreg('"') == 'keep-unnamed', 'refine must not clobber registers')
      assert(#vim.api.nvim_buf_get_extmarks(test_buf, ns, 0, -1, {}) == 0, 'refine must clean up extmarks')
      local call2 = read_call()
      assert(call2.stdin == 'Refine the following content.\n```\nbad sentence one\nbad sentence two\n```',
        'refine stdin mismatch: ' .. vim.inspect(call2.stdin))
      assert(vim.tbl_contains(call2.argv, '--no-session') and vim.tbl_contains(call2.argv, '--no-tools'),
        'default_args must be forwarded to pi')
      local cfg_lua_dir = vim.fn.stdpath('config') .. '/lua'
      assert(vim.tbl_contains(call2.argv, '--extension')
        and vim.tbl_contains(call2.argv, cfg_lua_dir .. '/pi-model-fallback.ts')
        and vim.tbl_contains(call2.argv, '--fallback-chain-profile')
        and vim.tbl_contains(call2.argv, cfg_lua_dir .. '/pi-model-fallback.json'),
        'default fallback extension and profile must be forwarded to pi: ' .. vim.inspect(call2.argv))

      -- 3) Visual refine() charwise on last line of buffer.
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'prefix raw text suffix' })
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'polished text' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_win_set_cursor(0, { 1, 7 })
      vim.cmd('normal! v7l')
      gpt.refine()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'refine v last-line must finish')
      assert(vim.deep_equal(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false), {
        'prefix raw text suffix',
        '',
        'polished text',
      }), 'refine last-line buffer mismatch: ' .. vim.inspect(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)))
      assert(read_call().stdin == 'Refine the following content.\n```\nraw text\n```', 'charwise visual selection mismatch')

      -- 4) Insert complete() mid-word English + cursor follow + UTF-8 Chinese + context slicing.
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'The quick br jumps over the lazy dog.' })
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'thinking_delta', delta = 'thinking' } }) },
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'own' } }) },
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = ' fox' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_win_set_cursor(0, { 1, 12 })
      gpt.complete()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'complete mid-word must finish')
      assert(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)[1] == 'The quick brown fox jumps over the lazy dog.',
        'mid-word completion mismatch: ' .. vim.inspect(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)))
      assert(read_call().stdin == 'Generate the most likely completion for overall context coherence, based on the context before and/or after the <CURSOR>.\n```\nThe quick br<CURSOR> jumps over the lazy dog.\n```',
        'complete cursor marker mismatch')
      assert(#vim.api.nvim_buf_get_extmarks(test_buf, ns, 0, -1, {}) == 0, 'complete must clean up extmarks')

      -- UTF-8 Chinese mid-sentence completion
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { '你好世界' })
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = '，美丽的' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_win_set_cursor(0, { 1, 6 })
      gpt.complete()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'complete UTF-8 must finish')
      assert(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)[1] == '你好，美丽的世界',
        'UTF-8 completion mismatch: ' .. vim.inspect(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)))

      -- Context window slicing + multi-line completion + trailing newline trim
      gpt.setup(vim.tbl_deep_extend('force', vim.deepcopy(user_cfg), {
        cmd = mock_pi,
        complete = { lines_before = 2, lines_after = 1, cursor_marker = '<CURSOR>' },
      }))
      local ctx_lines = {}
      for i = 1, 8 do ctx_lines[i] = 'line ' .. i end
      ctx_lines[5] = 'line 5!'
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, ctx_lines)
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = ' added\nline 5b\n' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_win_set_cursor(0, { 5, 6 })
      gpt.complete()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'complete context slice must finish')
      assert(read_call().stdin == 'Generate the most likely completion for overall context coherence, based on the context before and/or after the <CURSOR>.\n```\nline 3\nline 4\nline 5<CURSOR>!\nline 6\n```',
        'context window slice mismatch: ' .. vim.inspect(read_call().stdin))
      local after_ctx = vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)
      assert(after_ctx[5] == 'line 5 added' and after_ctx[6] == 'line 5b!' and after_ctx[7] == 'line 6',
        'multi-line completion mismatch: ' .. vim.inspect(after_ctx))

      -- 5) Error handling: stopReason = "error" notifies and leaves buffer untouched.
      local captured_err
      vim.notify = function(msg, level) captured_err = { msg, level } end
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'keep me intact' })
      write_spec({
        exit_code = 1,
        chunks = {
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'error', errorMessage = 'mock api failure' } }) },
        },
      })
      vim.api.nvim_win_set_cursor(0, { 1, 4 })
      gpt.complete()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'error job must exit')
      vim.notify = orig_notify
      assert(captured_err and captured_err[1]:find('mock api failure', 1, true), 'error notification missing')
      assert(captured_err[2] == vim.log.levels.ERROR, 'error level mismatch')
      assert(vim.deep_equal(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false), { 'keep me intact' }),
        'error path must not modify buffer')
      assert(#vim.api.nvim_buf_get_extmarks(test_buf, ns, 0, -1, {}) == 0, 'error path must clear extmarks')

      -- 6) cancel() stops slow job and removes spinner extmarks immediately.
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'cancel test line' })
      write_spec({ sleep = 5, chunks = {} })
      vim.api.nvim_win_set_cursor(0, { 1, 6 })
      gpt.complete()
      assert(gpt.is_running(), 'slow job must be active')
      assert(#vim.api.nvim_buf_get_extmarks(test_buf, ns, 0, -1, {}) > 0, 'spinner extmark must appear while waiting')
      assert(gpt.cancel() == true, 'gpt.cancel() must stop active job')
      assert(not gpt.is_running(), 'gpt.cancel() must clear active state')
      assert(#vim.api.nvim_buf_get_extmarks(test_buf, ns, 0, -1, {}) == 0, 'gpt.cancel() must remove extmarks')
      assert(vim.deep_equal(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false), { 'cancel test line' }))

      -- 7) prompt_refine() loads prompt_refiner.md lazily with YAML frontmatter stripped.
      gpt.setup(vim.tbl_extend('force', vim.deepcopy(user_cfg), { cmd = mock_pi }))
      vim.fn.setreg('v', 'keep-v')
      vim.fn.setreg('"', 'keep-unnamed')
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, {
        'draft prompt line',
        'trailing line',
      })
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = '## Refined prompt\n\nClean contract.' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.prompt_refine()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'prompt_refine must finish')
      assert(vim.deep_equal(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false), {
        'draft prompt line',
        '',
        '## Refined prompt',
        '',
        'Clean contract.',
        'trailing line',
      }), 'prompt_refine buffer mismatch: ' .. vim.inspect(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)))
      assert(vim.fn.getreg('v') == 'keep-v' and vim.fn.getreg('"') == 'keep-unnamed', 'prompt_refine must not clobber registers')
      assert(#vim.api.nvim_buf_get_extmarks(test_buf, ns, 0, -1, {}) == 0, 'prompt_refine must clean up extmarks')
      local pr_call = read_call()
      assert(pr_call.stdin == 'Refine the following prompt according to the ChatGPT Standard. Return prompt-only output.\n```\ndraft prompt line\n```',
        'prompt_refine stdin mismatch: ' .. vim.inspect(pr_call.stdin))
      local sp_idx
      for i, arg in ipairs(pr_call.argv) do
        if arg == '--system-prompt' then sp_idx = i break end
      end
      assert(sp_idx and type(pr_call.argv[sp_idx + 1]) == 'string', 'prompt_refine must pass --system-prompt')
      local pr_sys = pr_call.argv[sp_idx + 1]
      assert(vim.startswith(pr_sys, '# Role'), 'prompt_refine system prompt must strip YAML frontmatter and start at # Role')
      assert(pr_sys:find('# Output contract', 1, true) ~= nil, 'prompt_refine system prompt must include body content')
      assert(pr_sys:find('mode: primary', 1, true) == nil and pr_sys:find('model: openai/gpt-6.2-astra', 1, true) == nil,
        'prompt_refine system prompt must not include frontmatter metadata')

      -- 8) Per-mode pi arguments (`extra_args` and `default_args`) stay isolated per mode.
      gpt.setup(vim.tbl_deep_extend('force', vim.deepcopy(user_cfg), {
        cmd = mock_pi,
        default_args = { '--no-session', '--no-tools' },
        extra_args = { '--thinking', 'off' },
        refine = {
          extra_args = { '--model', 'refine-model' },
        },
        prompt_refine = {
          default_args = { '--no-session' },
          extra_args = { '--model', 'prompt-model', '--thinking', 'high' },
        },
        complete = {
          extra_args = { '--model', 'complete-model' },
        },
      }))
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'ok' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })

      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'mode refine text' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.refine()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'mode refine must finish')
      local refine_argv = read_call().argv
      assert(vim.deep_equal(
        { unpack(refine_argv, 1, 6) },
        { '--no-session', '--no-tools', '--thinking', 'off', '--model', 'refine-model' }
      ), 'refine per-mode argv mismatch: ' .. vim.inspect(refine_argv))
      assert(not vim.tbl_contains(refine_argv, 'prompt-model') and not vim.tbl_contains(refine_argv, 'complete-model'),
        'refine must not receive other mode args')

      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'mode prompt text' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.prompt_refine({ extra_args = { '--verbose' } })
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'mode prompt_refine must finish')
      local pr_mode_argv = read_call().argv
      assert(vim.deep_equal(
        { unpack(pr_mode_argv, 1, 8) },
        { '--no-session', '--thinking', 'off', '--model', 'prompt-model', '--thinking', 'high', '--verbose' }
      ), 'prompt_refine per-mode argv mismatch: ' .. vim.inspect(pr_mode_argv))
      assert(not vim.tbl_contains(pr_mode_argv, '--no-tools'), 'prompt_refine mode default_args must override global default_args')

      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'hello ' })
      vim.api.nvim_win_set_cursor(0, { 1, 6 })
      gpt.complete()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'mode complete must finish')
      local complete_argv = read_call().argv
      assert(vim.deep_equal(
        { unpack(complete_argv, 1, 6) },
        { '--no-session', '--no-tools', '--thinking', 'off', '--model', 'complete-model' }
      ), 'complete per-mode argv mismatch: ' .. vim.inspect(complete_argv))

      -- Empty per-mode default_args `{}` clears default_args for that mode only.
      gpt.setup({
        cmd = mock_pi,
        default_args = { '--no-session' },
        prompt_refine = { default_args = {} },
      })
      assert(#gpt.get_config().prompt_refine.default_args == 0, 'setup must preserve empty mode default_args {}')
      assert(vim.deep_equal(gpt.get_config().default_args, { '--no-session' }), 'mode default_args {} must not clear global default_args')
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'clear defaults test' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.prompt_refine()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'prompt_refine {} defaults must finish')
      assert(read_call().argv[1] == '--mode', 'prompt_refine with default_args = {} must omit default_args: ' .. vim.inspect(read_call().argv))

      -- 9) system_prompt / system_prompt_file overrides and missing-file error handling.
      gpt.setup({
        cmd = mock_pi,
        prompt_refine = { system_prompt = 'inline prompt refiner' },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'override inline test' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.prompt_refine()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'inline prompt_refine override must finish')
      local inline_argv = read_call().argv
      local inline_sp_idx
      for i, arg in ipairs(inline_argv) do
        if arg == '--system-prompt' then inline_sp_idx = i break end
      end
      assert(inline_sp_idx and inline_argv[inline_sp_idx + 1] == 'inline prompt refiner',
        'inline system_prompt must override default prompt_refine system_prompt_file')

      local hr_file = tmp_dir .. '/no_frontmatter_hr.md'
      vim.fn.writefile({
        'First section',
        '---',
        'Second section',
      }, hr_file)
      gpt.setup({
        cmd = mock_pi,
        refine = { system_prompt_file = hr_file },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'hr preserve test' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.refine()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'custom system_prompt_file refine must finish')
      local hr_argv = read_call().argv
      local hr_sp_idx
      for i, arg in ipairs(hr_argv) do
        if arg == '--system-prompt' then hr_sp_idx = i break end
      end
      assert(hr_sp_idx and hr_argv[hr_sp_idx + 1] == 'First section\n---\nSecond section',
        'mid-document horizontal rule --- must be preserved when no leading frontmatter exists')

      local missing_err
      vim.notify = function(msg, level) missing_err = { msg, level } end
      gpt.setup({
        cmd = mock_pi,
        prompt_refine = { system_prompt_file = tmp_dir .. '/does_not_exist.md' },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'keep untouched' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      local missing_job = gpt.prompt_refine()
      vim.notify = orig_notify
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'nx', false)
      assert(missing_job == nil, 'missing system_prompt_file must return nil')
      assert(not gpt.is_running(), 'missing system_prompt_file must not start a job')
      assert(missing_err and missing_err[1]:find('failed to read system_prompt_file', 1, true),
        'missing system_prompt_file must notify error')
      assert(missing_err[2] == vim.log.levels.ERROR, 'missing system_prompt_file error level mismatch')
      assert(vim.deep_equal(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false), { 'keep untouched' }),
        'missing system_prompt_file must leave buffer untouched')
      assert(#vim.api.nvim_buf_get_extmarks(test_buf, ns, 0, -1, {}) == 0,
        'missing system_prompt_file must leave no extmarks')

      -- 10) Embedded triple-backtick fence widening and custom complete cursor_marker wrapper.
      gpt.setup(vim.tbl_extend('force', vim.deepcopy(user_cfg), { cmd = mock_pi }))
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'ok' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, {
        '```lua',
        'print(1)',
        '```',
      })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V2j')
      gpt.prompt_refine()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'fenced prompt_refine must finish')
      assert(read_call().stdin == 'Refine the following prompt according to the ChatGPT Standard. Return prompt-only output.\n````\n```lua\nprint(1)\n```\n````',
        'embedded triple-backtick content must widen outer fence to 4 backticks: ' .. vim.inspect(read_call().stdin))

      gpt.setup(vim.tbl_deep_extend('force', vim.deepcopy(user_cfg), {
        cmd = mock_pi,
        complete = { cursor_marker = '<HERE>' },
      }))
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'hello world' })
      vim.api.nvim_win_set_cursor(0, { 1, 5 })
      gpt.complete()
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'custom marker complete must finish')
      assert(read_call().stdin == 'Generate the most likely completion for overall context coherence, based on the context before and/or after the <HERE>.\n```\nhello<HERE> world\n```',
        'custom cursor_marker must be substituted in both instruction and fenced context: ' .. vim.inspect(read_call().stdin))

      -- 11) Floating top-right status popup opens with resolved pi target and auto-closes.
      local function get_editor_floats()
        local floats = {}
        for _, w in ipairs(vim.api.nvim_list_wins()) do
          local cfg = vim.api.nvim_win_get_config(w)
          if cfg.relative == 'editor' then
            local b = vim.api.nvim_win_get_buf(w)
            floats[#floats + 1] = {
              win = w,
              cfg = cfg,
              lines = vim.api.nvim_buf_get_lines(b, 0, -1, false),
            }
          end
        end
        return floats
      end

      local agent_dir = tmp_dir .. '/agent_dir'
      vim.fn.mkdir(agent_dir, 'p')
      vim.fn.writefile({
        vim.json.encode({
          defaultProvider = 'ths',
          defaultModel = 'deepseek-v4.1-flash',
          defaultThinkingLevel = 'high',
        }),
      }, agent_dir .. '/settings.json')

      -- Default model/thinking resolved from settings.json; auto-closes after completion.
      gpt.setup(vim.tbl_deep_extend('force', vim.deepcopy(user_cfg), {
        cmd = mock_pi,
        extra_args = { '--agent-dir', agent_dir },
      }))
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_start', message = { role = 'assistant', provider = 'ths', model = 'deepseek-v4.1-flash' } }) },
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = ' world' } }), delay = 0.08 },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'hello' })
      vim.api.nvim_win_set_cursor(0, { 1, 5 })
      gpt.complete()
      local floats1 = get_editor_floats()
      assert(#floats1 == 1, 'floating notice popup must open when complete() starts, got ' .. #floats1)
      assert(floats1[1].cfg.anchor == 'NE' and floats1[1].cfg.focusable == false,
        'floating notice must be non-focusable top-right (NE)')
      assert(floats1[1].lines[1] == ' Running pi with ths/deepseek-v4.1-flash @high for your request. ',
        'floating notice text mismatch: ' .. vim.inspect(floats1[1].lines))
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'notice complete must finish')
      assert(#get_editor_floats() == 0, 'floating notice popup must auto-close on completion')

      -- Per-mode `--model provider/model:thinking` and `message_start` live update.
      gpt.setup(vim.tbl_deep_extend('force', vim.deepcopy(user_cfg), {
        cmd = mock_pi,
        extra_args = { '--agent-dir', agent_dir },
        refine = { extra_args = { '--model', 'openai-codex/gpt-6.2-astra:medium' } },
        prompt_refine = { extra_args = { '--model', 'gpt-6.2-sol', '--thinking', 'low' } },
      }))
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'refined' } }), delay = 0.08 },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'refine notice test' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.refine()
      local floats2 = get_editor_floats()
      assert(#floats2 == 1 and floats2[1].lines[1] == ' Running pi with openai-codex/gpt-6.2-astra @medium for your request. ',
        'refine notice text mismatch: ' .. vim.inspect(floats2))
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'notice refine must finish')
      assert(#get_editor_floats() == 0, 'refine notice popup must auto-close')

      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_start', message = { role = 'assistant', provider = 'openai-codex', model = 'gpt-6.2-sol' } }), delay = 0.05 },
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'refined prompt' } }), delay = 0.08 },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'prompt notice test' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.prompt_refine()
      local floats3_init = get_editor_floats()
      assert(#floats3_init == 1 and floats3_init[1].lines[1] == ' Running pi with gpt-6.2-sol @low for your request. ',
        'prompt_refine initial notice mismatch: ' .. vim.inspect(floats3_init))
      assert(vim.wait(3000, function()
        local fs = get_editor_floats()
        return #fs == 1 and fs[1].lines[1] == ' Running pi with openai-codex/gpt-6.2-sol @low for your request. '
      end, 10), 'message_start must update popup with resolved provider/model')
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'notice prompt_refine must finish')
      assert(#get_editor_floats() == 0, 'prompt_refine notice popup must auto-close')

      -- Auto-close on cancel() and on error without blocking error notification.
      write_spec({ sleep = 5, chunks = {} })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'cancel notice' })
      vim.api.nvim_win_set_cursor(0, { 1, 6 })
      gpt.complete()
      assert(#get_editor_floats() == 1, 'popup must be open before cancel')
      assert(gpt.cancel() == true)
      assert(#get_editor_floats() == 0, 'popup must auto-close on cancel()')

      local notice_err
      vim.notify = function(msg, level) notice_err = { msg, level } end
      write_spec({
        exit_code = 1,
        chunks = {
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'error', errorMessage = 'notice error test' } }), delay = 0.05 },
        },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'error notice' })
      vim.api.nvim_win_set_cursor(0, { 1, 5 })
      gpt.complete()
      assert(#get_editor_floats() == 1, 'popup must open before error exit')
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'notice error job must exit')
      vim.notify = orig_notify
      assert(#get_editor_floats() == 0, 'popup must auto-close on error exit')
      assert(notice_err and notice_err[1]:find('notice error test', 1, true) and notice_err[2] == vim.log.levels.ERROR,
        'error notification must still fire after popup auto-closes')

      -- Disabled via notice.enabled = false.
      gpt.setup(vim.tbl_deep_extend('force', vim.deepcopy(user_cfg), {
        cmd = mock_pi,
        notice = { enabled = false },
      }))
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'ok' } }), delay = 0.05 },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })
      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'disabled notice' })
      vim.api.nvim_win_set_cursor(0, { 1, 8 })
      gpt.complete()
      assert(#get_editor_floats() == 0, 'popup must not open when notice.enabled = false')
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'disabled-notice job must finish')

      -- 12) Model fallback / retry turn rolls back partial failed text, updates notice, and clears api_error.
      local fallback_notifs = {}
      vim.notify = function(msg, level) fallback_notifs[#fallback_notifs + 1] = { msg, level } end
      gpt.setup(vim.tbl_deep_extend('force', vim.deepcopy(user_cfg), {
        cmd = mock_pi,
        extra_args = { '--agent-dir', agent_dir },
      }))
      write_spec({
        chunks = {
          { data = json_ev({ type = 'message_start', message = { role = 'assistant', provider = 'amr-link', model = 'deepseek-v4.1-flash' } }) },
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'partial bad ' } }) },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'error', errorMessage = 'upstream 503' } }) },
          { data = json_ev({ type = 'message_start', message = { role = 'assistant', provider = 'minimax-cn', model = 'MiniMax-M3.1-Flash' } }), delay = 0.05 },
          { data = json_ev({ type = 'message_update', assistantMessageEvent = { type = 'text_delta', delta = 'clean fallback output' } }), delay = 0.05 },
          { data = json_ev({ type = 'message_end', message = { role = 'assistant', stopReason = 'stop', content = {} } }) },
        },
      })

      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'source line', 'next line' })
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.cmd('normal! V')
      gpt.refine()
      assert(vim.wait(3000, function()
        local fs = get_editor_floats()
        return #fs == 1 and fs[1].lines[1] == ' Running pi with minimax-cn/MiniMax-M3.1-Flash @high for your request. '
      end, 10), 'refine fallback must update floating popup to fallback model and @high thinking')
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'refine fallback must finish')
      assert(#get_editor_floats() == 0, 'refine fallback popup must auto-close')
      assert(vim.deep_equal(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false), {
        'source line',
        '',
        'clean fallback output',
        'next line',
      }), 'refine fallback must roll back partial failed text: ' .. vim.inspect(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)))
      assert(#fallback_notifs == 0, 'refine fallback must not emit error notification: ' .. vim.inspect(fallback_notifs))

      vim.api.nvim_buf_set_lines(test_buf, 0, -1, false, { 'hello !' })
      vim.api.nvim_win_set_cursor(0, { 1, 6 })
      gpt.complete()
      assert(vim.wait(3000, function()
        local fs = get_editor_floats()
        return #fs == 1 and fs[1].lines[1] == ' Running pi with minimax-cn/MiniMax-M3.1-Flash @high for your request. '
      end, 10), 'complete fallback must update floating popup to fallback model and @high thinking')
      assert(vim.wait(3000, function() return not gpt.is_running() end, 20), 'complete fallback must finish')
      vim.notify = orig_notify
      assert(#get_editor_floats() == 0, 'complete fallback popup must auto-close')
      assert(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)[1] == 'hello clean fallback output!',
        'complete fallback must roll back partial failed text: ' .. vim.inspect(vim.api.nvim_buf_get_lines(test_buf, 0, -1, false)))
      assert(#fallback_notifs == 0, 'complete fallback must not emit error notification: ' .. vim.inspect(fallback_notifs))
    end

    local ok_gpt, err_gpt = xpcall(run_gpt_tests, debug.traceback)
    vim.notify = orig_notify
    pcall(gpt.cancel)
    vim.fn.setreg('v', saved_v)
    vim.fn.setreg('"', saved_unnamed)
    pcall(vim.api.nvim_buf_delete, test_buf, { force = true })
    vim.fn.delete(tmp_dir, 'rf')
    assert(ok_gpt, err_gpt)
  end
end

local ok, err = xpcall(assertions, debug.traceback)
if not ok then
  io.stderr:write('Lua configuration smoke tests FAILED\n' .. tostring(err) .. '\n')
  vim.cmd('cquit 1')
else
  -- Deliberate error-path tests must not leave residue in :messages. (The one
  -- E486 echo on stderr happens at raise time and cannot be cleared afterwards
  -- without `:silent!`, which would let the rest of the mapping corrupt the buffer.)
  vim.cmd('silent! messages clear')
  assert(vim.fn.execute('messages') == '', 'a passing run must leave :messages empty')
  print('Lua configuration smoke tests passed')
end

-- Not covered here on purpose. Each needs a real terminal UI or a live service,
-- and a headless assertion for them would be a lie rather than a guard:
--   * TermOpen's `startinsert` and any Terminal-mode behaviour: a headless run
--     has no TUI to switch into Insert mode, so only the map rhs is checked.
--   * Select / Operator-pending behaviour beyond the existing maparg and
--     `Vizt`/`<Bar>` checks; feeding keys in those modes needs the same
--     cursor-state machinery a TUI provides.
--   * VimEnter opening _machine_specific.lua: `--headless` never fires VimEnter.
--   * fzf pickers (:Files, :Rg, :RG, :GGrep happy path) and the coc popup flows
--     (<Tab>/<CR> completion, :Format/:Fold/:OR, CursorHold highlight): they
--     need fzf's terminal UI or a started coc service.
--   * CompileRunGcc branches for c/cpp/java/sh/html/markdown/tex/js/go: each
--     needs a compiler/toolchain/browser, so only the python branch (and the
--     unsupported-filetype notify path) are executed.
