-- Plugin globals and legacy-plugin integration.
local g = vim.g
local home_dir = vim.fn.expand('~')
local map = vim.keymap.set
local cmd = function(mode, lhs, command, opts)
  opts = opts or {}
  map(mode, lhs, '<Cmd>' .. command .. '<CR>', opts)
end
local plugmap = function(mode, lhs, rhs, opts)
  opts = vim.tbl_extend('force', { remap = true }, opts or {})
  map(mode, lhs, rhs, opts)
end

-- Plugin options previously sourced from plugconfig/*.vim.
-- Core airline_theme, airline_powerline_fonts, and airline_extensions are set
-- before plug#end() in lua/config/plugins.lua so airline initializes once with
-- the final settings.
g.airline_section_x = '%{ScrollStatus()} '
local ok, value = pcall(vim.fn['airline#section#create_right'], { 'filetype' })
if ok then g.airline_section_y = value end
ok, value = pcall(vim.fn['airline#section#create'], {
  '%#__accent_bold#%3l%#__restore__#/%L', ' ',
  '%#__accent_bold#%3v%#__restore__#/%3{virtcol("$") - 1}',
})
if ok then g.airline_section_z = value end

g.bullets_enabled_file_types = { 'markdown', 'text', 'gitcommit', 'scratch' }
g.bullets_mapping_leader = 'z'

g.closetag_filenames = '*.html,*.xhtml,*.phtml'
g.closetag_xhtml_filenames = '*.xhtml,*.jsx,*.tsx'
g.closetag_filetypes = 'html,xhtml,phtml'
g.closetag_xhtml_filetypes = 'xhtml,jsx,javascriptreact,typescriptreact'
g.closetag_emptyTags_caseSensitive = 0
g.closetag_regions = {
  ['typescript.tsx'] = 'jsxRegion,tsxRegion',
  ['javascript.jsx'] = 'jsxRegion',
  ['typescriptreact'] = 'jsxRegion,tsxRegion',
  ['javascriptreact'] = 'jsxRegion',
}
g.closetag_shortcut = '>'

g.coc_global_extensions = {
  'coc-sh', 'coc-texlab', 'coc-vimtex', 'coc-html', 'coc-json', 'coc-yank',
  'coc-gitignore', 'coc-vimlsp', 'coc-lists', 'coc-git',
  'coc-translator', 'coc-yaml', 'coc-actions', 'coc-diagnostic',
  'coc-pyright', 'coc-syntax', 'coc-tsserver',
}
-- coc-prettier paints "Prettier Error" in the statusline whenever its binary is
-- missing — even on filetypes it would never format — so only install it when
-- prettier is actually available.
if vim.fn.executable('prettier') == 1 then
  table.insert(g.coc_global_extensions, 'coc-prettier')
end
-- Keep completion navigation deterministic: Coc owns <Tab>, while
-- Copilot is available on an explicit key that does not collide with snippets.
g.copilot_enabled = false
g.copilot_no_tab_map = true
g.copilot_filetypes = { md = false, tex = false, csv = false }
-- copilot.vim 1.38.0 (git 25f7397) ships `dist/language-server.js` as
-- CommonJS: 44 `require(` calls, zero `import`. Node 22+ decides a bare `.js`
-- file's module type from the *nearest* package.json, and the nearest one for
-- `plugged/copilot.vim/dist/` used to be `~/package.json`, which declares
-- `"type": "module"` (it is there for @hyperbrowser/agent). Measured on node
-- 26.13.0: without a marker the agent exits 1 with
--   ReferenceError: require is not defined in ES module scope, you can use import instead
--   This file is being treated as an ES module because it has a '.js' file
--   extension and '/home/youshyee/package.json' contains "type": "module".
-- and `:Copilot status` then says "Copilot: Process exited with status 1".
-- With the marker below, node starts the same file normally: `node
-- dist/language-server.js --stdio` no longer exits 1 (it stays up speaking
-- LSP), and `:Copilot status` prints the enable/disable state instead.
-- `--experimental-default-type=commonjs` is gone in node 26 ("bad option"),
-- and renaming to `.cjs` would miss the plugin's hard-coded
-- `dist/language-server.js` path, so a package.json beside the agent is the
-- only lever. That file is untracked in the plugin clone (PlugClean, or a
-- reinstall, drops it), so re-assert it on startup when it is missing.
-- Nothing here makes Copilot work without auth: `g:copilot_enabled` stays
-- false, so the agent starts and reports "Disabled globally".
local copilot_dist = vim.fn.stdpath('config') .. '/plugged/copilot.vim/dist'
if
  vim.fn.filereadable(copilot_dist .. '/language-server.js') == 1
  and vim.fn.filereadable(copilot_dist .. '/package.json') == 0
then
  local ok_marker, marker_err = pcall(vim.fn.writefile, { '{"type":"commonjs"}' }, copilot_dist .. '/package.json')
  if not ok_marker then
    vim.notify('could not pin copilot dist package.json: ' .. tostring(marker_err), vim.log.levels.WARN)
  end
end
-- Copilot is deferred (`on = 'Copilot'`), so `copilot#Accept()` does not exist
-- until the plugin is loaded. A plain expr mapping to that function throws
-- E117 on first use. This callback loads the plugin on first key press (the
-- documented vim-plug API) and only falls back to the literal <M-CR> keycode —
-- with no error — if the load genuinely fails.
local function copilot_accept()
  local ok, result = pcall(vim.fn['copilot#Accept'], '')
  if not ok and vim.fn.exists('*copilot#Accept') == 0 then
    -- `plug#load` was itself pcall'ed and its failure discarded: when the plugin
    -- is missing from `plugged/` every <M-CR> silently inserted a literal key.
    -- Report the load failure once, then fall back to the literal key.
    local loaded = pcall(vim.fn['plug#load'], 'copilot.vim')
    if not loaded then
      vim.notify('Copilot is not installed/loadable: run :PlugInstall (copilot.vim)',
        vim.log.levels.WARN)
    else
      ok, result = pcall(vim.fn['copilot#Accept'], '')
    end
  end
  if ok and type(result) == 'string' then
    return result
  end
  return vim.api.nvim_replace_termcodes('<M-CR>', true, false, true)
end
vim.keymap.set('i', '<M-CR>', copilot_accept, {
  expr = true,
  replace_keycodes = false,
  silent = true,
  desc = 'Accept Copilot suggestion',
})

g.EasyMotion_do_mapping = 0
g.EasyMotion_do_shade = 0
g.EasyMotion_smartcase = 1
plugmap({ 'n', 'v', 'o' }, "'", '<Plug>(easymotion-bd-f)')

g.floaterm_keymap_toggle = '<F1>'
g.floaterm_keymap_next = '<F2>'
g.floaterm_keymap_prev = '<F3>'
g.floaterm_keymap_new = '<F4>'
g.floaterm_gitcommit = 'floaterm'
g.floaterm_autoinsert = 1
g.floaterm_width = 0.8
g.floaterm_height = 0.8
g.floaterm_wintitle = 0
g.floaterm_autoclose = 1
-- Explicit <F1>-<F4> maps trigger the lazy-loaded vim-floaterm command shims
-- on first keypress in both Normal and Terminal modes.
for key, command in pairs({
  ['<F1>'] = 'FloatermToggle',
  ['<F2>'] = 'FloatermNext',
  ['<F3>'] = 'FloatermPrev',
  ['<F4>'] = 'FloatermNew',
}) do
  map('n', key, ':' .. command .. '<CR>', { silent = true, desc = command })
  map('t', key, '<C-\\><C-n>:' .. command .. '<CR>', { silent = true, desc = command })
end

-- Lazy-load bridge for vimspector functions invoked from which-key.
vim.api.nvim_create_user_command('VimspectorCall', function(opts)
  if vim.g.loaded_vimpector ~= 1 then
    local ok_load, err = pcall(vim.fn['plug#load'], 'vimspector')
    if not ok_load then
      vim.notify('Failed to load vimspector: ' .. tostring(err), vim.log.levels.ERROR)
      return
    end
  end
  local fn_name = 'vimspector#' .. opts.args
  local ok_call, call_err = pcall(vim.fn[fn_name])
  if not ok_call then
    vim.notify('vimspector#' .. opts.args .. ' failed: ' .. tostring(call_err), vim.log.levels.ERROR)
  end
end, { nargs = 1, desc = 'Lazy-load vimspector and call vimspector#<fn>()' })

-- Smart split-preserving buffer delete (replaces raw :bdelete in <Space>q).
vim.api.nvim_create_user_command('BufDelete', function(opts)
  local target = vim.api.nvim_get_current_buf()
  if not opts.bang and vim.bo[target].modified then
    vim.notify(string.format('E89: No write since last change for buffer %d (add ! to override)', target), vim.log.levels.ERROR)
    return
  end

  local wins = vim.fn.win_findbuf(target)
  if #wins > 0 then
    local replacement = nil
    local alt = vim.fn.bufnr('#')
    if alt > 0 and alt ~= target and vim.api.nvim_buf_is_valid(alt) and vim.bo[alt].buflisted then
      replacement = alt
    else
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        if b ~= target and vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted then
          replacement = b
          break
        end
      end
    end
    if not replacement then
      replacement = vim.api.nvim_create_buf(true, false)
    end
    for _, win in ipairs(wins) do
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_set_buf(win, replacement)
      end
    end
  end

  pcall(vim.api.nvim_buf_delete, target, { force = opts.bang })
end, { bang = true, desc = 'Delete buffer without closing window splits' })

cmd('n', '\\gb', 'Git blame')

g.fzf_action = { ['ctrl-t'] = 'tab split', ['ctrl-x'] = 'split', ['ctrl-v'] = 'vsplit' }
g.fzf_history_dir = '~/.local/share/fzf-history'
g.fzf_buffers_jump = 1
-- Only advertise a tag generator when ctags actually exists: otherwise :Tags/:BTags
-- stops at an interactive "tags not found. Generate? (y/N)" prompt and, if confirmed,
-- dies with `sh: ctags: command not found` and "Failed to create tags".
if vim.fn.executable('ctags') == 1 then g.fzf_tags_command = 'ctags -R' end
g.fzf_layout = {
  up = '~90%',
  window = { width = 0.8, height = 0.8, yoffset = 0.5, xoffset = 0.5, highlight = 'Todo', border = 'sharp' },
}
vim.env.FZF_DEFAULT_OPTS = '--layout=reverse --inline-info'
vim.env.FZF_DEFAULT_COMMAND = "rg --files --hidden --glob '!.git/**'"
g.fzf_colors = {
  fg = { 'fg', 'Normal' }, bg = { 'bg', 'Normal' }, hl = { 'fg', 'Comment' },
  ['fg+'] = { 'fg', 'CursorLine', 'CursorColumn', 'Normal' },
  ['bg+'] = { 'bg', 'CursorLine', 'CursorColumn' }, ['hl+'] = { 'fg', 'Statement' },
  info = { 'fg', 'PreProc' }, border = { 'fg', 'Ignore' }, prompt = { 'fg', 'Conditional' },
  pointer = { 'fg', 'Exception' }, marker = { 'fg', 'Keyword' }, spinner = { 'fg', 'Label' },
  header = { 'fg', 'Comment' },
}

local function fzf_preview(opts, position)
  if position then return vim.fn['fzf#vim#with_preview'](opts, position) end
  return vim.fn['fzf#vim#with_preview'](opts)
end
vim.api.nvim_create_user_command('Files', function(opts)
  vim.fn['fzf#vim#files'](opts.args, fzf_preview({ options = { '--layout=reverse', '--inline-info' } }), opts.bang and 1 or 0)
end, { bang = true, nargs = '?', complete = 'dir' })
vim.api.nvim_create_user_command('Rg', function(opts)
  local query = opts.args
  local escaped = vim.fn.shellescape(query)
  -- `|| true`: rg exits 1 when nothing matches, and fzf#vim#grep renders that
  -- exit status as a "[Command failed]" banner in the picker header.
  local command = 'rg --column --line-number --hidden --smart-case --no-heading --color=always '
    .. escaped .. ' || true'
  local preview = opts.bang and fzf_preview({ options = '--delimiter : --nth 4..' }, 'up:60%')
    or fzf_preview({ options = '--delimiter : --nth 4.. -e' }, 'right:50%', '?')
  vim.fn['fzf#vim#grep'](command, 1, preview, opts.bang and 1 or 0)
end, { bang = true, nargs = '*' })
local function ripgrep_fzf(query, fullscreen)
  local fmt = 'rg --column --line-number --no-heading --color=always --smart-case %s || true'
  local initial = string.format(fmt, vim.fn.shellescape(query))
  local reload = string.format(fmt, '{q}')
  local spec = { options = { '--phony', '--query', query, '--bind', 'change:reload:' .. reload } }
  vim.fn['fzf#vim#grep'](initial, 1, fzf_preview(spec), fullscreen and 1 or 0)
end
vim.api.nvim_create_user_command('RG', function(opts)
  ripgrep_fzf(opts.args, opts.bang)
end, { bang = true, nargs = '*' })
vim.keymap.set('i', '<C-x><C-f>', function()
  return vim.fn['fzf#vim#complete#path']('rg --files')
end, { expr = true })
vim.keymap.set('i', '<C-x><C-p>', function()
  return vim.fn['fzf#vim#complete#path']('locate /')
end, { expr = true })
vim.api.nvim_create_user_command('GGrep', function(opts)
  local root = vim.fn.systemlist('git rev-parse --show-toplevel')[1]
  if vim.v.shell_error ~= 0 or type(root) ~= 'string' or root == '' or vim.fn.isdirectory(root) ~= 1 then
    vim.notify('GGrep: not inside a git work tree', vim.log.levels.WARN)
    return
  end
  local preview = fzf_preview({ dir = root })
  -- `|| true`: git grep exits 1 on a zero-match search; fzf#vim#grep would
  -- otherwise show "[Command failed: …]" in the picker header.
  local command = 'git grep --line-number ' .. vim.fn.shellescape(opts.args) .. ' || true'
  vim.fn['fzf#vim#grep'](command, 0, preview, opts.bang and 1 or 0)
end, { bang = true, nargs = '*' })

-- `:Tags` shells out to universal-ctags only when `tagfiles()` is empty: fzf.vim
-- asks "tags not found. Generate? (y/N)" and then runs `g:fzf_tags_command`. With
-- no ctags binary that prompt is a dead end, so `:Tags` is replaced only while no
-- tags file is available; as soon as one exists (a project `tags` file, or `&tags`)
-- the override delegates to fzf.vim's own implementation, which needs no ctags.
-- `:BTags` has no such escape hatch: it always pipes `ctags -f -` over the current
-- buffer, so with no ctags it throws ("Failed to extract tags"), hence the
-- unconditional replacement. With ctags installed neither override exists.
if vim.fn.executable('ctags') == 0 then
  local function tags_notice(name)
    vim.notify(':' .. name .. ' needs universal-ctags; install it to search tags', vim.log.levels.WARN)
  end
  vim.api.nvim_create_user_command('Tags', function(opts)
    if #vim.fn.tagfiles() > 0 then
      -- Same call as plugin/fzf.vim's own `:Tags` definition.
      vim.fn['fzf#vim#tags'](opts.args,
        vim.fn['fzf#vim#with_preview']({ placeholder = '--tag {2}:{-1}:{3..}' }),
        opts.bang and 1 or 0)
      return
    end
    tags_notice('Tags')
  end, { bang = true, nargs = '*', force = true })
  vim.api.nvim_create_user_command('BTags', function()
    tags_notice('BTags')
  end, { bang = true, nargs = '*', force = true })
end

-- GitGutter. Signs belong to coc-git; gitgutter keeps CursorHold refresh and hunk maps.
g.gitgutter_signs = 0
g.gitgutter_map_keys = 0
g.gitgutter_override_sign_column_highlight = 0
g.gitgutter_preview_win_floating = 1
cmd('n', '\\gf', 'GitGutterFold')
cmd('n', '\\h', 'GitGutterPreviewHunk')
cmd('n', '\\-', 'GitGutterPrevHunk')
cmd('n', '\\=', 'GitGutterNextHunk')

g.goyo_width = 120
g.goyo_linenr = 10
g.goyo_height = '90%'

g.mkdp_auto_start = 0
g.mkdp_auto_close = 1
g.mkdp_refresh_slow = 0
g.mkdp_command_for_global = 0
g.mkdp_open_to_the_world = 0
g.mkdp_open_ip = ''
-- `_machine_specific.lua` owns this setting. Keep a portable fallback for
-- machines that do not define one.
g.mkdp_browser = g.mkdp_browser or (vim.fn.exepath('chromium') ~= '' and 'chromium' or 'xdg-open')
g.mkdp_echo_preview_url = 0
g.mkdp_browserfunc = ''
g.mkdp_preview_options = {
  mkit = vim.empty_dict(), katex = vim.empty_dict(), uml = vim.empty_dict(), maid = vim.empty_dict(), disable_sync_scroll = 0,
  sync_scroll_type = 'middle', hide_yaml_meta = 1, sequence_diagrams = vim.empty_dict(),
  flowchart_diagrams = vim.empty_dict(), content_editable = false, disable_filename = 0, toc = vim.empty_dict(),
}
g.mkdp_markdown_css = ''
g.mkdp_highlight_css = ''
g.mkdp_port = ''
g.mkdp_page_title = '「${name}」'
g.mkdp_images_path = g.mkdp_images_path or (home_dir .. '/.markdown_images')
g.mkdp_filetypes = { 'markdown' }
g.mkdp_theme = 'dark'
g.mkdp_combine_preview = 0
g.mkdp_combine_preview_auto_refresh = 1

g.vmt_cycle_list_item_markers = 1
g.vmt_fence_text = 'TOC'
g.vmt_fence_closing_text = '/TOC'
g.maximizer_set_default_mapping = 0
g.maximizer_set_mapping_with_bang = 0

g.python_highlight_all = 1
g.vim_jsx_pretty_colorful_config = 1
g.no_csv_maps = 1

g.rainbow_pairs = { { '(', ')' }, { '[', ']' }, { '{', '}' } }
g.rainbow_conf = {
  guifgs = { '#858580', '#8FBCBB', '#D08770', '#A3BE8C', '#EBCB8B', '#B48EAD', '#80a880', '#887070' },
  ctermfgs = { 'lightblue', 'lightyellow', 'lightcyan', 'lightmagenta' }, guis = { '' }, cterms = { '' },
  operators = '_,_',
  parentheses = { 'start=/(/ end=/)/ fold', 'start=/\\[/ end=/\\]/ fold', 'start=/{/ end=/}/ fold' },
  separately = {
    ['*'] = vim.empty_dict(), markdown = { parentheses_options = 'containedin=markdownCode contained' },
    lisp = { guifgs = { '#858580', '#8FBCBB', '#D08770', '#A3BE8C', '#EBCB8B', '#B48EAD', '#80a880', '#887070' } },
    tex = { guifgs = { '#858580', '#8FBCBB', '#D08770', '#A3BE8C', '#EBCB8B', '#B48EAD', '#80a880', '#887070' } },
    jsx = { guifgs = { '#858580', '#8FBCBB', '#D08770', '#A3BE8C', '#EBCB8B', '#B48EAD', '#80a880', '#887070' } },
    haskell = { parentheses = { 'start=/(/ end=/)/ fold', 'start=/\\[/ end=/\\]/ fold', 'start=/\\v\\{\\ze[^-]/ end=/}/ fold' } },
    vim = { parentheses_options = 'containedin=vimFuncBody' }, perl = { syn_name_prefix = 'perlBlockFoldRainbow' },
    stylus = { parentheses = { 'start=/{/ end=/}/ fold contains=@colorableGroup' } }, css = 0,
  },
}
g.rainbow_active = 1

g.ranger_map_keys = 0
g.bclose_no_plugin_maps = 1
g.ranger_replace_netrw = 1
g.rooter_patterns = { '__vim_project_root', '.git/' }

g.table_mode_disable_mappings = 1
g.table_mode_cell_text_object_i_map = 'k<Bar>'
g.table_mode_map_prefix = '\\t'
g.tcomment_maps = 0
map({ 'n', 'v', 'o' }, 'z/', ':TComment<CR>')
cmd('n', 'z;', 'TCommentRight')

g.UltiSnipsListSnippets = '<c-x><c-s>'
g.tex_flavor = 'latex'
g.UltiSnipsExpandTrigger = '<C-l>'
g.UltiSnipsJumpForwardTrigger = '<C-j>'
g.UltiSnipsJumpBackwardTrigger = '<c-k>'
g.UltiSnipsSnippetDirectories = { 'UltiSnips' }

g.undotree_DiffAutoOpen = 1
g.undotree_SetFocusWhenToggle = 1
g.undotree_ShortIndicators = 1
g.undotree_WindowLayout = 2
g.undotree_DiffpanelHeight = 8
g.undotree_SplitWidth = 24

g.bookmark_no_default_key_mappings = 1
for lhs, rhs in pairs({ mm = '<Plug>BookmarkToggle', ma = '<Plug>BookmarkAnnotate', ml = '<Plug>BookmarkShowAll', mn = '<Plug>BookmarkNext', mp = '<Plug>BookmarkPrev', mC = '<Plug>BookmarkClear', mX = '<Plug>BookmarkClearAll' }) do
  plugmap('n', lhs, rhs)
end
g.bookmark_save_per_working_dir = 1
g.bookmark_auto_save = 1
g.bookmark_highlight_lines = 1
g.bookmark_manage_per_buffer = 1
g.bookmark_center = 1
g.bookmark_auto_close = 1
g.bookmark_location_list = 1

g.vimtex_view_general_viewer = 'zathura'
g.vimtex_mappings_enabled = 0
g.vimtex_text_obj_enabled = 1
g.vimtex_motion_enabled = 1
g.vimtex_format_enabled = 1
g.vimtex_fold_enabled = 1
g.vimtex_log_verbose = 0

g.AutoPairsMapSpace = 0
-- No plugin here uses the Node.js provider (`:node`): coc.nvim spawns its own
-- node process and markdown-preview calls the `node` binary directly, so the
-- provider only produced a "Missing neovim npm package" health warning.
g.loaded_node_provider = 0
g.loaded_perl_provider = 0
g.loaded_ruby_provider = 0

-- Plugin mappings.
cmd('n', '\\f', 'Autoformat', { desc = 'Autoformat buffer' })
vim.keymap.set('ca', 'sudowrite', function()
  return (vim.fn.getcmdtype() == ':' and vim.fn.getcmdline() == 'sudowrite') and 'SudaWrite' or 'sudowrite'
end, { expr = true })
vim.keymap.set('ca', 'sw', function()
  return (vim.fn.getcmdtype() == ':' and vim.fn.getcmdline() == 'sw') and 'SudaWrite' or 'sw'
end, { expr = true })
plugmap('n', 's', '<plug>(SubversiveSubstitute)')
plugmap('n', 'ss', '<plug>(SubversiveSubstituteLine)')
-- Prefill the cmdline on purpose (matches the original `vnoremap zt :Tabularize /`):
-- the user types the delimiter and presses <CR> to complete it.
map('v', 'zt', ':Tabularize /', { remap = false, desc = 'Tabularize (type delimiter)' })
