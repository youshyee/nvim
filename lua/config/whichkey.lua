-- which-key.vim registration (the original plugin is retained for parity).
-- Leaders and mapping timeouts are defined centrally before plugin startup.
local config_dir = vim.fn.stdpath('config')
local python3 = vim.g.python3_host_prog
if type(python3) ~= 'string' or python3 == '' then python3 = vim.fn.exepath('python3') end
if python3 == '' then python3 = 'python3' end
local python_current = vim.fn.exepath('pythonnvim')
if python_current == '' then python_current = python3 end
vim.g.which_key_sep = '→'
vim.g.which_key_use_floating_win = 1
vim.g.which_key_floating_relative_win = 1
vim.g.which_key_floating_opts = { width = '-3', height = '-2', row = '2', col = '5' }
-- `a s` uses <Plug>(coc-translator-p): coc-translator contributes no `:CocCommand`
-- (verified: no `commands` in package.json, no registerCommand in lib/index.js), and
-- every translate variant needs a prompt/selection. CoC registers this <Plug> map
-- itself ~2 s after startup (workspace.registerKeymap -> doKeymap), so it resolves
-- once the extension is active, not at startup.
local m = {
  [';'] = { ':Commands', 'command search' }, o = { ':RangerNewTab', 'open ranger in tab' }, O = { ':Ranger', 'open ranger' },
  b = { ':Buffers', 'switch buffer' }, f = { ':Files', 'open file' }, h = { ':History', 'recent files' }, t = { ':tabnew', 'new tab' },
  e = { ':ConfigHealth', 'environment status' },
  k = { ':call Show_documentation()', 'show doc' }, l = { ':Lines', 'line search' }, n = { ':Snippets', 'snippets' }, q = { ':BufDelete', 'delete buffer' },
  r = { '<C-W>v', 'split right' }, R = { ':vsplit term://zsh', 'split term' }, u = { ':UndotreeToggle', 'undo tree' },
  y = { ':CocList -A --normal yank', 'yank list' }, ['['] = { 'bprevious', 'previous-buffer' }, [']'] = { 'bnext', 'next-buffer' },
  ['\\'] = { '<Plug>(coc-format)', 'Format' }, z = { 'Goyo', 'zen' },
  a = { name = '+actions', A = { '<Plug>(coc-codeaction-selected)', 'coc action' }, a = { '<Plug>(coc-codeaction)', 'coc action' }, s = { '<Plug>(coc-translator-p)', 'translation' }, m = { '<Plug>MarkdownPreviewToggle', 'MD preview' }, r = { ':RunFile', 'compile/run current file' }, t = { ':TableModeToggle', 'table mode!' }, c = { ':set spell!', 'Spell Check' }, n = { ':UltiSnipsEdit', 'edit snippets' }, v = { ':e ' .. vim.fn.fnameescape(config_dir .. '/init.lua'), 'edit nvim' }, i = { ':e ' .. vim.fn.fnameescape(vim.fn.expand('~/.config/i3/config')), 'edit i3' }, z = { ':e ' .. vim.fn.fnameescape(vim.fn.expand('~/.config/zsh/zshrc')), 'edit zsh' } },
  d = { name = '+debug', r = { ':VimspectorCall Restart', 'restart' }, S = { ':VimspectorCall StepOut', 'stepout' }, b = { ':VimspectorCall ToggleBreakpoint', 'toggle breakpoint' }, c = { '<Plug>VimspectorToggleConditionalBreakpoint', 'condition breakpoint' }, d = { ':VimspectorCall Continue', 'continue' }, e = { '<Plug>VimspectorBalloonEval', 'evaluate' }, l = { ':VimspectorCall Launch', 'Launch' }, o = { ':VimspectorCall StepOver', 'step over' }, q = { ':VimspectorCall Reset', 'stop' }, t = { ':VimspectorCall RunToCursor', 'runto' }, s = { ':VimspectorCall StepInto', 'stepinto' }, w = { ':VimspectorCall AddWatch', 'add watch' } },
  w = { name = '+window', ['='] = { '<C-W>=', 'balance windows' }, D = { ':windo diffoff', 'window diff off' }, b = { '<C-W>s', 'split below' }, d = { ':windo diffthis', 'window diff' }, h = { ':windo wincmd K', 'to hs' }, r = { '<C-W>v', 'split right' }, v = { ':windo wincmd H', 'to vs' }, w = { ':MaximizerToggle', 'toggle wind max' } },
  s = { name = '+search', ['/'] = { ':History/', '/ history' }, C = { ':Colors', 'color schemes' }, G = { ':GFiles?', 'modified git files' }, M = { ':Maps', 'normal maps' }, T = { ':Tags', 'project tags' }, X = { ':BCommits', 'buffer commits' }, b = { ':BLines', 'current buffer' }, c = { ':Commits', 'commits' }, g = { ':GFiles', 'git files' }, j = { ':History:', 'command history' }, l = { ':Lines', 'lines' }, m = { ':Marks', 'marks' }, p = { ':Helptags', 'help tags' }, ['s'] = { ':BTags', 'buffer tags' }, S = { ':Snippets', 'snippets' }, t = { ':Rg', 'text Rg' }, w = { ':Windows', 'search windows' }, y = { ':Filetypes', 'file types' }, z = { ':FZF', 'FZF' } },
  g = { name = '+git', a = { ':Git add .' , 'add all' }, A = { ':Git add %', 'add current' }, b = { ':Git blame', 'blame' }, B = { ':GBrowse', 'browse' }, D = { ':Git diff', 'diff' }, d = { ':Gdiffsplit', 'diff split' }, f = { ':GitGutterFold', 'hunk fold' }, g = { ':FloatermNew lazygit', 'lazygit' }, G = { ':GGrep', 'git grep' }, H = { ':GitGutterLineHighlightsToggle', 'highlight hunks' }, h = { ':GitGutterPreviewHunk', 'preview hunk' }, i = { ':CocList gitignore', 'gitignore' }, j = { ':GitGutterNextHunk', 'next hunk' }, k = { ':GitGutterPrevHunk', 'prev hunk' }, l = { ':Git log', 'log' }, m = { ':vert Git commit -av', 'message' }, p = { ':Git push', 'push' }, P = { ':Git pull', 'pull' }, S = { ':GitGutterStageHunk', 'stage hunk' }, s = { ':Git status', 'status' }, t = { ':GitGutterSignsToggle', 'toggle signs' }, u = { ':GitGutterUndoHunk', 'undo hunk' } },
  j = { name = '+lsp', ['.'] = { ':CocConfig', 'config' }, a = { '<Plug>(coc-codeaction)', 'line action' }, A = { '<Plug>(coc-codeaction-selected)', 'selected action' }, e = { ':CocList extensions', 'extensions' }, f = { '<Plug>(coc-format-selected)', 'format selected' }, d = { ':CocList diagnostics', 'diagnostics' }, l = { ':CocList', 'Coclist' }, n = { '<Plug>(coc-diagnostic-next)', 'next diagnostic' }, p = { '<Plug>(coc-diagnostic-prev)', 'prev diagnostic' }, j = { '<Plug>(coc-diagnostic-next-error)', 'next error' }, J = { '<Plug>(coc-diagnostic-prev-error)', 'prev error' }, o = { ':CocList outline', 'outline' }, O = { '<Plug>(coc-openlink)', 'open link' }, q = { '<Plug>(coc-fix-current)', 'quickfix' }, r = { '<Plug>(coc-rename)', 'rename' }, s = { ':CocList -I symbols', 'references' }, S = { ':CocList snippets', 'snippets' }, U = { ':CocUpdate', 'update CoC' }, z = { ':CocDisable', 'disable CoC' }, Z = { ':CocEnable', 'enable CoC' } },
  T = { name = '+terminal', f = { ':FloatermNew fzf', 'fzf' }, h = { ':FloatermNew htop', 'htop' }, n = { ':FloatermNew node', 'node' }, p = { ':FloatermNew ' .. vim.fn.shellescape(python3), 'Python 3' }, P = { ':FloatermNew ' .. vim.fn.shellescape(python_current), 'Python current env' }, r = { ':FloatermNew ranger', 'ranger' }, t = { ':FloatermToggle', 'toggle' }, v = { ':vsplit term://zsh', 'vsplit term' } },
}
vim.g.which_key_map = m
vim.keymap.set('n', '<Space>', ":<c-u>WhichKey '<Space>'<CR>", { silent = true })
vim.keymap.set('v', '<Space>', ":<c-u>WhichKeyVisual  '<Space>'<CR>", { silent = true })
-- which_key#register is an autoload function: call it directly so the <Space>
-- description map is registered for both normal and visual mode. A bare pcall
-- here hid a real failure: without the registration the <Space> mappings above
-- still exist, so every leader press turns into E492 instead of opening the
-- menu. Report the failure once instead of swallowing it.
local ok_register, register_err = pcall(vim.fn['which_key#register'], '<Space>', m)
if not ok_register then
  vim.notify('which-key registration failed: ' .. tostring(register_err), vim.log.levels.WARN)
end
-- Same highlight links as the original config.
vim.cmd([[
highlight default link WhichKey          Operator
highlight default link WhichKeySeperator DiffAdded
highlight default link WhichKeyGroup     Identifier
highlight default link WhichKeyDesc      Function
]])
