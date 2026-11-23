-- Plugin declarations (kept on vim-plug so the existing installation is reused).
local plug = vim.fn['plug#']
local function add(repo, opts)
  if opts == nil then
    plug(repo)
  else
    plug(repo, opts)
  end
end

-- Globals that MUST be set before plug#end() so plugins observe them at load time.
-- Disable vim-polyglot's 2,044 Vimscript ftdetect autocmds (Neovim 0.12's native
-- Lua filetype.lua handles detection), duplicate sleuth (autoindent), and sensible.
-- Polyglot's enhanced syntax/, indent/, and ftplugin/ files stay active.
vim.g.polyglot_disabled = { 'autoindent', 'sensible', 'ftdetect' }

-- Replace legacy Python-host fcitx.vim with lua/config/ime.lua.
vim.g.loaded_fcitx = 1

-- Disable vim-sleuth's slow Vimscript auto-scanner (replaced by lua/config/indent.lua).
vim.g.sleuth_automatic = 0

-- Disable unused NERDTree/Unite/Denite/CtrlP hooks in vim-devicons (drops 8 unused
-- FileType autocmds and a 200 ms CursorHold autocmd).
vim.g.webdevicons_enable_nerdtree = 0
vim.g.webdevicons_conceal_nerdtree_brackets = 0
vim.g.NERDTreeUpdateOnCursorHold = 0
vim.g.NERDTreeGitStatusUpdateOnCursorHold = 0
vim.g.webdevicons_enable_unite = 0
vim.g.webdevicons_enable_denite = 0
vim.g.webdevicons_enable_vimfiler = 0
vim.g.webdevicons_enable_ctrlp = 0
vim.g.webdevicons_enable_flagship_statusline = 0
vim.g.webdevicons_enable_startify = 1

-- Airline settings set before load: enable highlight caching and omit the unused
-- `nvimlsp` extension (~6.3 ms startup saved by not loading vim.lsp when CoC is active).
vim.g.airline_highlighting_cache = 1
vim.g.airline_theme = 'gruvbox'
vim.g.airline_powerline_fonts = 1
vim.g.airline_extensions = {
  'branch', 'hunks', 'fugitiveline', 'tabline', 'whitespace',
  'wordcount', 'coc', 'vimtex', 'bookmark',
}
vim.g['airline#extensions#whitespace#max_lines'] = 2000
vim.g['airline#extensions#tabline#formatter'] = 'unique_tail'

vim.fn['plug#begin'](vim.fn.stdpath('config') .. '/plugged')

local plugins = {
  'youshyee/gpt.nvim',
  'tpope/vim-speeddating',
  { repo = 'tomtom/tcomment_vim', opts = { on = { 'TComment', 'TCommentRight' } } },
  'tpope/vim-repeat',
  { repo = 'easymotion/vim-easymotion', opts = { on = '<Plug>(easymotion-bd-f)' } },
  'gcmt/wildfire.vim',
  'tpope/vim-surround',
  'svermeulen/vim-subversive',
  { repo = 'github/copilot.vim', opts = { on = 'Copilot' } },
  { repo = 'tpope/vim-sleuth', opts = { on = 'Sleuth' } },
  'sheerun/vim-polyglot',
  'airblade/vim-rooter',
  'vim-airline/vim-airline',
  'ojroques/vim-scrollstatus',
  'ajmwagar/vim-deus',
  'crusoexia/vim-dracula',
  'lunarvim/colorschemes',
  'folke/tokyonight.nvim',
  'morhetz/gruvbox',
  'tomasr/molokai',
  { repo = 'junegunn/fzf', opts = { ['do'] = function() vim.fn['fzf#install']() end } },
  'junegunn/fzf.vim',
  'francoiscabrol/ranger.vim',
  'rbgrouleff/bclose.vim',
  {
    repo = 'puremourning/vimspector',
    opts = {
      ['do'] = './install_gadget.py --enable-python',
      on = {
        'VimspectorInstall', 'VimspectorUpdate', 'VimspectorReset',
        'VimspectorWatch', 'VimspectorEval',
        '<Plug>VimspectorToggleConditionalBreakpoint',
        '<Plug>VimspectorBalloonEval',
      },
    },
  },
  { repo = 'neoclide/coc.nvim', opts = { branch = 'release' } },
  'SirVer/ultisnips',
  'honza/vim-snippets',
  { repo = 'mbbill/undotree', opts = { on = 'UndotreeToggle' } },
  'tpope/vim-fugitive',
  -- CoC Git owns Git signs; GitGutter remains for hunk actions only.
  -- Eager, not `on=`: master loaded it at startup, and a lazy load makes the
  -- first `\h` press a no-op. The shim loads the plugin and runs the command in
  -- the same keypress, but `hunk#preview` bails out while the buffer's repo path
  -- is still the async placeholder (-1); the path is only filled in by the
  -- BufEnter autocmd the plugin installs when it loads, which is too late for
  -- that first command. Measured in a TUI: first `\h` left 1 window, second
  -- opened the preview. Eager loading costs 0.86 ms self (median of 9
  -- --startuptime runs of plugin/gitgutter.vim), so the no-op is not worth it.
  'airblade/vim-gitgutter',
  { repo = 'szw/vim-maximizer', opts = { on = 'MaximizerToggle' } },
  { repo = 'lervag/vimtex', opts = { ['for'] = { 'tex', 'plaintex', 'bib' } } },
  { repo = 'iamcco/markdown-preview.nvim', opts = { ['do'] = function() vim.fn['mkdp#util#install']() end, ['for'] = { 'markdown', 'vim-plug' } } },
  -- Eager, not `on=`: verified with -V9 that the E31 came from vim-plug's
  -- s:dobufread replaying BufRead when the shim loads a plugin that ships an
  -- ftplugin/ dir. The replay runs the markdown ftplugin's b:undo_ftplugin,
  -- whose last line is Neovim runtime's own `sil! exe "nunmap <buffer> ]]"` —
  -- and unlike `sil! nunmap <buffer> ]]`, the `sil! exe "…"` form does NOT
  -- suppress E31 (measured: `silent! nunmap <buffer> zzz` -> errmsg '', while a
  -- missing map still leaves E31 from the `exe` form). table-mode is the only
  -- deferred plugin with an ftplugin/ dir, so it is the only one that can trip
  -- this. Loading it eagerly means the plugin is present before any markdown
  -- buffer exists, so no replay and no E31. Cost: 0.33 ms self (median of 9
  -- --startuptime runs of plugin/table-mode.vim); master loaded it eagerly.
  'dhruvasagar/vim-table-mode',
  { repo = 'mzlogin/vim-markdown-toc', opts = { ['for'] = { 'gitignore', 'markdown' } } },
  { repo = 'dkarter/bullets.vim', opts = { ['for'] = { 'markdown', 'text', 'gitcommit', 'scratch' } } },
  { repo = 'alvan/vim-closetag', opts = { ['for'] = { 'html', 'xhtml', 'phtml', 'xml', 'javascriptreact', 'typescriptreact', 'javascript.jsx', 'typescript.tsx', 'vue', 'svelte' } } },
  { repo = 'mattn/emmet-vim', opts = { ['for'] = { 'html', 'css', 'scss', 'less', 'javascript', 'javascriptreact', 'typescript', 'typescriptreact', 'vue', 'svelte', 'xml', 'xhtml', 'php', 'eruby', 'markdown' } } },
  'jiangmiao/auto-pairs',
  'theniceboy/antovim',
  { repo = 'godlygeek/tabular', opts = { on = { 'Tabularize', 'AddTabularPattern' } } },
  {
    repo = 'voldikss/vim-floaterm',
    opts = {
      on = {
        'FloatermNew', 'FloatermToggle', 'FloatermNext', 'FloatermPrev',
        'FloatermFirst', 'FloatermLast', 'FloatermKill', 'FloatermShow',
        'FloatermHide', 'FloatermSend', 'FloatermUpdate',
      },
    },
  },
  { repo = 'mg979/vim-visual-multi', opts = { branch = 'master' } },
  { repo = 'Chiel92/vim-autoformat', opts = { on = { 'Autoformat', 'AutoformatLine' } } },
  { repo = 'junegunn/goyo.vim', opts = { on = 'Goyo' } },
  'MattesGroeger/vim-bookmarks',
  -- vim-eunuch stays eager: its plugin file installs the insert-mode <CR>
  -- wrapper (EunuchNewLine) that expands a "#!" shebang into the interpreter.
  -- Deferring it to the :Delete trigger left insert <CR> without that wrapper.
  'tpope/vim-eunuch',
  'liuchengxu/vim-which-key',
  'mhinz/vim-startify',
  'ryanoasis/vim-devicons',
  'luochen1990/rainbow',
  { repo = 'lambdalisue/suda.vim', opts = { on = { 'SudaRead', 'SudaWrite' } } },
  'makerj/vim-pdf',
}
for _, spec in ipairs(plugins) do
  if type(spec) == 'string' then
    add(spec)
  else
    add(spec.repo, spec.opts)
  end
end
vim.fn['plug#end']()

require('config.plugin_settings')
require('config.coc')
require('config.whichkey')
require('config.extras')
