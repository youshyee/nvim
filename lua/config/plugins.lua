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
  'tomtom/tcomment_vim',
  'tpope/vim-repeat',
  'easymotion/vim-easymotion',
  'gcmt/wildfire.vim',
  'tpope/vim-surround',
  'svermeulen/vim-subversive',
  'github/copilot.vim',
  'RRethy/vim-illuminate',
  'tpope/vim-sleuth',
  'sheerun/vim-polyglot',
  'airblade/vim-rooter',
  'skywind3000/asynctasks.vim',
  'skywind3000/asyncrun.vim',
  'vim-airline/vim-airline',
  'ojroques/vim-scrollstatus',
  -- vim-airline and vim-xtabline already provide status/buffer UI.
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
  'mbbill/undotree',
  'tpope/vim-fugitive',
  -- CoC Git owns Git signs; GitGutter remains for hunk actions only.
  'airblade/vim-gitgutter',
  'szw/vim-maximizer',
  'lervag/vimtex',
  { repo = 'iamcco/markdown-preview.nvim', opts = { ['do'] = function() vim.fn['mkdp#util#install']() end, ['for'] = { 'markdown', 'vim-plug' } } },
  { repo = 'dhruvasagar/vim-table-mode', opts = { on = 'TableModeToggle' } },
  { repo = 'mzlogin/vim-markdown-toc', opts = { ['for'] = { 'gitignore', 'markdown' } } },
  'dkarter/bullets.vim',
  'alvan/vim-closetag',
  'mattn/emmet-vim',
  'jiangmiao/auto-pairs',
  'moll/vim-bbye',
  'theniceboy/antovim',
  'godlygeek/tabular',
  'voldikss/vim-floaterm',
  { repo = 'mg979/vim-visual-multi', opts = { branch = 'master' } },
  'Chiel92/vim-autoformat',
  'junegunn/goyo.vim',
  'MattesGroeger/vim-bookmarks',
  'tpope/vim-eunuch',
  'liuchengxu/vim-which-key',
  'mhinz/vim-startify',
  'ryanoasis/vim-devicons',
  'luochen1990/rainbow',
  'wincent/terminus',
  'lambdalisue/suda.vim',
  'makerj/vim-pdf',
  'kana/vim-textobj-user',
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
