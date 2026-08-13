-- which-key.vim registration (the original plugin is retained for parity).
vim.g.mapleader = ' '
vim.opt.timeoutlen = 500
vim.g.which_key_sep = '→'
vim.g.which_key_use_floating_win = 1
vim.g.which_key_floating_relative_win = 1
vim.g.which_key_floating_opts = { width = '-3', height = '-2', row = '2', col = '5' }
local m = {
  [';'] = { ':Commands', 'cmd search' }, o = { ':RangerNewTab', 'newtab ranger' }, O = { ':Ranger', 'ranger' },
  b = { ':Buffers', 'open buffers' }, f = { ':Files', 'search files' }, h = { ':History', 'recent open' }, t = { ':tabnew', 'new tab' },
  k = { ':call Show_documentation()', 'show doc' }, l = { ':Lines', 'line search' }, n = { ':Snippets', 'snippets' }, q = { ':bdelete', 'delete buffer' },
  r = { '<C-W>v', 'split right' }, R = { ':vsplit term://zsh', 'split term' }, u = { ':UndotreeToggle', 'undo tree' },
  y = { ':CocList -A --normal yank', 'yank list' }, ['['] = { 'bprevious', 'previous-buffer' }, [']'] = { 'bnext', 'next-buffer' },
  ['\\'] = { '<Plug>(coc-format)', 'Format' }, z = { 'Goyo', 'zen' },
  a = { name = '+actions', A = { '<Plug>(coc-codeaction-selected)', 'coc action' }, a = { '<Plug>(coc-codeaction)', 'coc action' }, s = { '<Plug>(coc-translator-p)', 'translation' }, m = { '<Plug>MarkdownPreviewToggle', 'MD preview' }, r = { ':call CompileRunGcc()', 'run' }, t = { ':TableModeToggle', 'table mode!' }, d = { ':AsyncRun debugcpfile', 'debug config copy' }, c = { ':set spell!', 'Spell Check' }, n = { ':UltiSnipsEdit', 'edit snippets' }, v = { ':e /home/youshyee/.config/nvim/init.lua', 'edit nvim' }, i = { ':e /home/youshyee/.config/i3/config', 'edit i3' }, z = { ':e /home/youshyee/.config/zsh/zshrc', 'edit zsh' } },
  d = { name = '+debug', r = { ':call vimspector#Restart()', 'restart' }, S = { ':call vimspector#StepOut()', 'stepout' }, b = { ':call vimspector#ToggleBreakpoint()', 'toggle breakpoint' }, c = { '<Plug>VimspectorToggleConditionalBreakpoint', 'condition breakpoint' }, d = { ':call vimspector#Continue()', 'continue' }, e = { '<Plug>VimspectorBalloonEval', 'evaluate' }, l = { ':call vimspector#Launch()', 'Launch' }, o = { ':call vimspector#StepOver()', 'step over' }, q = { ':call vimspector#Reset()', 'stop' }, t = { ':call vimspector#RunToCursor()', 'runto' }, s = { ':call vimspector#StepInto()', 'stepinto' }, w = { ':call vimspector#AddWatch()', 'add watch' } },
  w = { name = '+window', ['='] = { '<C-W>=', 'balance windows' }, D = { ':windo diffoff', 'window diff off' }, b = { '<C-W>s', 'split below' }, d = { ':windo diffthis', 'window diff' }, h = { ':windo wincmd K', 'to hs' }, r = { '<C-W>v', 'split right' }, s = { ':call WindowSwap#EasyWindowSwap()', 'swap window' }, t = { ':tabe', 'new tab' }, v = { ':windo wincmd H', 'to vs' }, w = { ':MaximizerToggle', 'toggle wind max' } },
  s = { name = '+search', ['/'] = { ':History/', '/ history' }, C = { ':Colors', 'color schemes' }, G = { ':GFiles?', 'modified git files' }, M = { ':Maps', 'normal maps' }, T = { ':Tags', 'project tags' }, X = { ':BCommits', 'buffer commits' }, b = { ':BLines', 'current buffer' }, c = { ':Commits', 'commits' }, f = { ':Files', 'files' }, g = { ':GFiles', 'git files' }, h = { ':History', 'file history' }, j = { ':History:', 'command history' }, l = { ':Lines', 'lines' }, m = { ':Marks', 'marks' }, p = { ':Helptags', 'help tags' }, ['s'] = { ':BTags', 'buffer tags' }, S = { ':Snippets', 'snippets' }, t = { ':Rg', 'text Rg' }, w = { ':Windows', 'search windows' }, y = { ':Filetypes', 'file types' }, z = { ':FZF', 'FZF' } },
  g = { name = '+git', a = { ':Git add .' , 'add all' }, A = { ':Git add %', 'add current' }, b = { ':Git blame', 'blame' }, B = { ':GBrowse', 'browse' }, D = { ':Git diff', 'diff' }, d = { ':Gdiffsplit', 'diff split' }, f = { ':GitGutterFold', 'hunk fold' }, g = { ':FloatermNew lazygit', 'lazygit' }, G = { ':GGrep', 'git grep' }, H = { ':GitGutterLineHighlightsToggle', 'highlight hunks' }, h = { '<Plug>(GitGutterPreviewHunk)', 'preview hunk' }, i = { ':CocList gitignore', 'gitignore' }, j = { '<Plug>(GitGutterNextHunk)', 'next hunk' }, k = { '<Plug>(GitGutterPrevHunk)', 'prev hunk' }, l = { ':Git log', 'log' }, m = { ':vert Git commit -av', 'message' }, p = { ':AsyncRun git push', 'push' }, o = { ':AsyncRun gmp', 'autopush' }, P = { ':AsyncRun git pull', 'pull' }, S = { '<Plug>(GitGutterStageHunk)', 'stage hunk' }, s = { ':Git status', 'status' }, t = { ':GitGutterSignsToggle', 'toggle signs' }, u = { '<Plug>(GitGutterUndoHunk)', 'undo hunk' } },
  j = { name = '+lsp', ['.'] = { ':CocConfig', 'config' }, a = { '<Plug>(coc-codeaction)', 'line action' }, A = { '<Plug>(coc-codeaction-selected)', 'selected action' }, e = { ':CocList extensions', 'extensions' }, f = { '<Plug>(coc-format-selected)', 'format selected' }, d = { ':CocList diagnostics', 'diagnostics' }, l = { ':CocList', 'Coclist' }, n = { '<Plug>(coc-diagnostic-next)', 'next diagnostic' }, p = { '<Plug>(coc-diagnostic-prev)', 'prev diagnostic' }, o = { ':CocList outline', 'outline' }, O = { '<Plug>(coc-openlink)', 'open link' }, q = { '<Plug>(coc-fix-current)', 'quickfix' }, r = { '<Plug>(coc-rename)', 'rename' }, s = { ':CocList -I symbols', 'references' }, S = { ':CocList snippets', 'snippets' }, U = { ':CocUpdate', 'update CoC' }, z = { ':CocDisable', 'disable CoC' }, Z = { ':CocEnable', 'enable CoC' } },
  T = { name = '+terminal', f = { ':FloatermNew fzf', 'fzf' }, h = { ':FloatermNew htop', 'htop' }, n = { ':FloatermNew node', 'node' }, p = { ':FloatermNew /home/youshyee/anaconda3/envs/torch/bin/ipython3', 'Python torch env' }, P = { ':FloatermNew /home/youshyee/.local/bin/pythonnvim', 'Python current env' }, r = { ':FloatermNew ranger', 'ranger' }, t = { ':FloatermToggle', 'toggle' }, v = { ':vsplit term://zsh', 'vsplit term' } },
  x = { name = '+tabline', b = { ':XTabListBuffers', 'list buffers' }, d = { ':XTabCloseBuffer', 'close buffer' }, D = { ':XTabDeleteTab', 'close tab' }, h = { ':XTabHideBuffer', 'hide buffer' }, i = { ':XTabInfo', 'info' }, l = { ':XTabLock', 'lock tab' }, m = { ':XTabMode', 'toggle mode' }, n = { ':tabNext', 'next tab' }, N = { ':XTabMoveBufferNext', 'buffer->' }, t = { ':tabnew', 'new tab' }, p = { ':tabprevious', 'prev tab' }, P = { ':XTabMoveBufferPrev', '<-buffer' }, x = { ':XTabPinBuffer', 'pin buffer' } },
}
vim.g.which_key_map = m
vim.keymap.set('n', '<Space>', '<Nop>')
vim.keymap.set('n', '<Space>', ":<c-u>WhichKey '<Space>'<CR>", { silent = true })
vim.keymap.set('v', '<Space>', ":<c-u>WhichKeyVisual  '<Space>'<CR>", { silent = true })
-- which_key#register is an autoload function: call it directly so the <Space>
-- description map is registered for both normal and visual mode.
pcall(vim.fn['which_key#register'], '<Space>', m)
-- Same highlight links as the original config.
vim.cmd([[
highlight default link WhichKey          Operator
highlight default link WhichKeySeperator DiffAdded
highlight default link WhichKeyGroup     Identifier
highlight default link WhichKeyDesc      Function
]])
