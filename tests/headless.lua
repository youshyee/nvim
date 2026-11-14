-- Deterministic smoke tests for the Lua configuration.
-- Run through `-c 'luafile …'` (see run.sh): `-l` script mode makes third-party
-- `expand('<afile>')` autocmds raise E495/E5555, which never happens interactively.
-- The whole body is wrapped so a failed assertion exits non-zero with a traceback.
local function rhs(mode, lhs)
  return vim.fn.maparg(lhs, mode, false, true).rhs
end

local function assertions()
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
  assert(o.confirm and o.autoread and o.jumpoptions == 'view' and o.undolevels == 10000)
  assert(o.wildmode == 'longest:full,full' and o.sessionoptions:find('skiprtp') ~= nil)
  local fo = vim.opt_global.formatoptions:get()
  assert(vim.opt_global.timeout:get() and vim.opt_global.timeoutlen:get() == 500)
  assert(vim.opt_global.ttimeout:get() and vim.opt_global.ttimeoutlen:get() == 50)
  -- formatoptions must match master's LIVE value, `tcqj`. master had
  -- `set formatoptions-=cro` but `-=` is ATOMIC: a flag is removed only when every
  -- letter of the list is present, and `r`/`o` are absent from the default `tcqj`,
  -- so that line removed nothing (measured: tcqj + -=cro -> tcqj, -=co -> tcqj,
  -- -=cq -> tj). Master therefore ran with `c` (comment continuation) ON. Do not
  -- "fix" this from the misleading master line: asserting not fo.c would be wrong.
  assert(fo.t and fo.c and fo.q and fo.j, 'formatoptions must stay at master\'s tcqj (got ' .. tostring(fo) .. ')')
  assert(vim.g.mapleader == ' ' and vim.g.maplocalleader == '\\')
  assert(type(vim.g.mkdp_browser) == 'string' and vim.g.mkdp_browser ~= '')
  assert(#vim.tbl_keys(vim.g.plugs) == 55)
  for _, name in ipairs({ 'fzf', 'coc.nvim', 'vimspector', 'markdown-preview.nvim', 'vim-visual-multi' }) do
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
  -- Buffer-local maps still take precedence: a buffer-local <C-j> hides the global one
  -- (this is exactly how UltiSnips installs <buffer><nowait> snippet-jump maps).
  vim.api.nvim_buf_set_keymap(0, 'i', '<C-j>', '<C-R>=1<CR>', { noremap = true, silent = true })
  do
    local bj = vim.fn.maparg('<C-j>', 'i', false, true)
    assert(bj.buffer == 1 and bj.rhs == '<C-R>=1<CR>', 'buffer-local <C-j> must win over the global alias')
    vim.api.nvim_buf_del_keymap(0, 'i', '<C-j>')
  end
  assert(vim.fn.maparg('<C-j>', 'i', false, true).buffer == 0, 'global <C-j> returns after the local map is deleted')
  assert(rhs('t', '<C-h>') == '<C-\\><C-n><C-w>h' and rhs('t', '<C-l>') == '<C-\\><C-n><C-w>l',
    'terminal <C-h>/<C-l> leave terminal mode and navigate')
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
  assert(vim.g.airline_theme == 'gruvbox' and vim.g.rainbow_active == 1)
  assert(vim.g.AutoPairsMapSpace == 0)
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
  for _, command in ipairs({ 'Goyo', 'UndotreeToggle', 'MaximizerToggle', 'TComment', 'Tabularize', 'Autoformat', 'GitGutter' }) do
    assert(vim.fn.exists(':' .. command) == 2, command .. ' deferred command shim')
  end
  -- GitGutter's `on=` must list every command the config/which-key invoke,
  -- otherwise the shim is never created (regression: \h threw E492).
  for _, command in ipairs({
    'GitGutter', 'GitGutterFold', 'GitGutterPreviewHunk', 'GitGutterNextHunk',
    'GitGutterPrevHunk', 'GitGutterStageHunk', 'GitGutterUndoHunk',
    'GitGutterSignsToggle', 'GitGutterLineHighlightsToggle',
  }) do
    assert(vim.fn.exists(':' .. command) == 2, command .. ' gitgutter shim')
  end
  for _, name in ipairs({ 'goyo.vim', 'undotree', 'vim-maximizer', 'tcomment_vim', 'tabular', 'vim-autoformat', 'vim-gitgutter', 'copilot.vim', 'suda.vim' }) do
    assert(vim.g.plugs[name] and vim.g.plugs[name].on ~= nil, name .. ' should be deferred')
  end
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
  assert(vim.fn.maparg('<C-g>p', 'n', false, true).callback ~= nil)
  assert(vim.g.copilot_enabled == false and vim.g.copilot_no_tab_map == true)
  assert(vim.fn.maparg('<Tab>', 'i', false, true).rhs == 'v:lua.CocTab()', 'Coc owns insert Tab')

  -- airline owns 'statusline'; coc.lua must not try to prepend to it.
  -- (airline installs a per-window value, e.g. %!airline#statusline(2).)
  assert(vim.o.statusline:match('^%%!airline#statusline%(%-?%d+%)$') ~= nil,
    'airline owns statusline, got: ' .. vim.o.statusline)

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

  -- gpt must stay unconfigured (and silent) without an API key.
  assert(vim.g.gpt_api_key == nil or type(vim.g.gpt_api_key) == 'string', 'gpt_api_key unset without ARK_API_KEY')
  if vim.env.ARK_API_KEY == nil or vim.env.ARK_API_KEY == '' then
    assert(vim.g.gpt_api_key == nil, 'gpt.setup must not run without ARK_API_KEY')
  end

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

  -- (3) Every <Plug> leaf in the which-key tree must resolve, or be listed here
  -- with the reason. e3f8736 shipped \h -> E492 by trimming a plugin's on=
  -- list without updating its <Plug> leaf; the suite only checked commands.
  do
    local expected_lazy = {
      -- resolved by coc once its service starts (measured: appears ~1-3 s in)
      ['as'] = '<Plug>(coc-translator-p)',
      -- only defined inside a markdown buffer (markdown-preview is ft-lazy)
      ['am'] = '<Plug>MarkdownPreviewToggle',
    }
    local missing = {}
    local function walk(t, path)
      for k, v in pairs(t) do
        if type(v) == 'table' then
          if v.name then
            walk(v, path .. k)
          else
            local cmd = tostring(v[1])
            if cmd:find('<Plug>', 1, true) then
              local lhs = path .. k
              local ok = vim.fn.maparg(cmd, 'n') ~= '' or vim.fn.maparg(cmd, 'x') ~= ''
              if not ok and expected_lazy[lhs] ~= cmd then
                missing[#missing + 1] = lhs .. '->' .. cmd
              end
            end
          end
        end
      end
    end
    walk(vim.g.which_key_map, '')
    assert(#missing == 0,
      'which-key <Plug> leaf(s) resolve to nothing: ' .. table.concat(missing, ', ') ..
        ' -- add to expected_lazy with the reason if that plugin is intentionally lazy')
  end

  -- Copilot is lazy: the mapping must not reference a missing autoload function.
  do
    local m = vim.fn.maparg('<M-CR>', 'i', false, true)
    assert(m.callback ~= nil, '<M-CR> must be a Lua callback, not a copilot#Accept() expr string')
    assert(m.rhs == nil or m.rhs == '', '<M-CR> must not map straight to copilot#Accept')
    assert(m.expr == 1)
    assert(vim.g.loaded_copilot == nil, 'copilot must stay unloaded at startup')
    local ok, result = pcall(m.callback)
    assert(ok, '<M-CR> callback must never throw E117')
    assert(type(result) == 'string', '<M-CR> callback must return a string')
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
