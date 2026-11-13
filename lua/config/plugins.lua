-- Plugin declarations (kept on vim-plug so the existing installation is reused).
local plug = vim.fn['plug#']
local function add(repo, opts)
  if opts == nil then
    plug(repo)
  else
    plug(repo, opts)
  end
end

vim.fn['plug#begin'](vim.fn.stdpath('config') .. '/plugged')

local plugins = {
  'youshyee/gpt.nvim',
  'tpope/vim-speeddating',
  { repo = 'tomtom/tcomment_vim', opts = { on = { 'TComment', 'TCommentRight' } } },
  'tpope/vim-repeat',
  'easymotion/vim-easymotion',
  'gcmt/wildfire.vim',
  'tpope/vim-surround',
  'svermeulen/vim-subversive',
  { repo = 'github/copilot.vim', opts = { on = 'Copilot' } },
  'RRethy/vim-illuminate',
  'tpope/vim-sleuth',
  'sheerun/vim-polyglot',
  'airblade/vim-rooter',
  { repo = 'skywind3000/asynctasks.vim', opts = { on = 'AsyncTask' } },
  'skywind3000/asyncrun.vim',
  'vim-airline/vim-airline',
  'ojroques/vim-scrollstatus',
  'ajmwagar/vim-deus',
  'crusoexia/vim-dracula',
  'lunarvim/colorschemes',
  'folke/tokyonight.nvim',
  'morhetz/gruvbox',
  'tomasr/molokai',
  'vim-scripts/fcitx.vim',
  { repo = 'junegunn/fzf', opts = { ['do'] = function() vim.fn['fzf#install']() end } },
  'junegunn/fzf.vim',
  'francoiscabrol/ranger.vim',
  'rbgrouleff/bclose.vim',
  { repo = 'puremourning/vimspector', opts = { ['do'] = './install_gadget.py --enable-python' } },
  { repo = 'neoclide/coc.nvim', opts = { branch = 'release' } },
  'SirVer/ultisnips',
  'honza/vim-snippets',
  { repo = 'mbbill/undotree', opts = { on = 'UndotreeToggle' } },
  'tpope/vim-fugitive',
  -- CoC Git owns Git signs; GitGutter remains for hunk actions only. Every
  -- command referenced by this config and which-key must be in `on=` or the
  -- shim is never created and the command does not exist at startup.
  { repo = 'airblade/vim-gitgutter', opts = { on = {
    'GitGutter', 'GitGutterFold', 'GitGutterPreviewHunk', 'GitGutterNextHunk',
    'GitGutterPrevHunk', 'GitGutterStageHunk', 'GitGutterUndoHunk',
    'GitGutterSignsToggle', 'GitGutterLineHighlightsToggle',
  } } },
  { repo = 'szw/vim-maximizer', opts = { on = 'MaximizerToggle' } },
  'lervag/vimtex',
  { repo = 'iamcco/markdown-preview.nvim', opts = { ['do'] = function() vim.fn['mkdp#util#install']() end, ['for'] = { 'markdown', 'vim-plug' } } },
  { repo = 'dhruvasagar/vim-table-mode', opts = { on = 'TableModeToggle' } },
  { repo = 'mzlogin/vim-markdown-toc', opts = { ['for'] = { 'gitignore', 'markdown' } } },
  'dkarter/bullets.vim',
  'alvan/vim-closetag',
  'mattn/emmet-vim',
  'jiangmiao/auto-pairs',
  'theniceboy/antovim',
  { repo = 'godlygeek/tabular', opts = { on = { 'Tabularize', 'AddTabularPattern' } } },
  'voldikss/vim-floaterm',
  { repo = 'mg979/vim-visual-multi', opts = { branch = 'master' } },
  { repo = 'Chiel92/vim-autoformat', opts = { on = { 'Autoformat', 'AutoformatLine' } } },
  { repo = 'junegunn/goyo.vim', opts = { on = 'Goyo' } },
  'MattesGroeger/vim-bookmarks',
  { repo = 'tpope/vim-eunuch', opts = { on = { 'Delete', 'Move', 'Rename', 'Chmod', 'Unlink', 'Remove', 'Mkdir', 'Copy', 'Duplicate', 'SudoWrite', 'SudoEdit', 'Wall', 'W' } } },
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
