## <center>The My NeoVim Config </center>

> This branch contains the **Lua** version of the configuration (migrated from
> the original Vimscript on branch `master`). Run `tests/run.sh` for the
> headless smoke tests.

## Requirements

Use Neovim 0.8.0 or newer for the current CoC release.
See the installation instructions [here](https://github.com/neovim/neovim/wiki/Installing-Neovim).

After installing Neovim:

1. Install the plugins with `:PlugInstall` (review updates with `:PlugDiff`, remove retired plugins with `:PlugClean`, and save a known-good `:PlugSnapshot` before upgrades).
2. Run `:checkhealth`; Python plugins require Python 3 and `pynvim`; CoC requires Node.js 20.19.0 or newer.
3. Install `ripgrep`, `ranger`, and `fzf` for file/search commands.
4. Install `xclip` for Linux/Xorg clipboard support.
5. A Nerd Font is optional but recommended for icons.
6. **Known issue:** `:AsyncRun` is broken on Neovim 0.12/Linux. `asyncrun.vim`
   runs `set noshellslash` guarded only by `&shellslash`, but Neovim exposes
   `'shellslash'` on every platform while refusing to *set* it outside
   MS-Windows, so each run emits `E519: Option not supported: noshellslash`.
   The job itself still starts and fills the quickfix list; the defect is
   upstream (fixed after the vendored commit by guarding on Windows). It
   affects `<Space>g p/o/P` (`:AsyncRun git push` / `gmp` / `git pull`) and
   `<Space>a d` (`:AsyncRun debugcpfile`). Not patched locally — update
   `asyncrun.vim` with `:PlugUpdate`. Verified: `&shellslash` is `true`,
   `exists('+shellslash')`/`has('shellslash')` are `0`, `vim.o.shellslash = false`
   raises E519, and `:silent! AsyncRun echo hi` suppresses the message only
   because `silent!` swallows it.

The generated `_machine_specific.lua` file is the place for machine-dependent
settings such as the Python 3 provider and Markdown browser. Do not hard-code
those paths in the shared Lua modules.

Run `bash tests/run.sh` after configuration changes to execute the headless
smoke tests.

## Startup

Measured on this machine (NVIM v0.12.6, headless): `nvim --headless -u init.lua
+qa` takes **68–86 ms** of internal `--startuptime` time across runs (observed:
68.234, 68.978, 69.916, 70.393, 75.003, 85.445 ms) and ≈0.078–0.099 s of shell
wall clock; opening a real `.py` file adds ≈13–20 ms. For scale, `-u NONE` alone
costs ≈3–4 ms internal and 0.012 s wall. Most of the remaining time is inside
`config.plugins` (vim-plug dispatch), polyglot and the gruvbox colorscheme; no
before/after speed-up figure is claimed here.

Two settings shape startup: `g:airline_theme = 'gruvbox'` is pinned in
`lua/config/plugin_settings.lua`, and airline extensions are whitelisted there so
only the ones in use are sourced. The pin does **not** remove the second theme
load: vim-airline itself dereferences `g:airline#themes#gruvbox#palette` while its
plugin file is sourced and then `:runtime`s the same file inside `switch_theme`,
so `--startuptime` shows two entries (≈0.70 ms + ≈0.64 ms). Removing the pin
entirely yields one load, because airline then picks the theme matching
`g:colors_name`; that behaviour was not adopted.

Plugins marked with vim-plug's `on=` are lazily loaded: the trigger command
exists as a shim, and the first use of that command loads the plugin. This is a
load gate only — the plugins are still declared and installed, so `:PlugUpdate`
and `:PlugClean` behave normally.

## Undeclared plugin directories

`plugged/` contains 7 directories that are not declared in
`lua/config/plugins.lua` and therefore are not in `runtimepath`:
`codi.vim`, `nvim-colorizer.lua`, `vim-bufferline`, `vim-css-color`,
`vim-instant-markdown`, `vim-signify`, `vim-xtabline`. They are inert. Delete
them manually (`rm -rf plugged/<dir>`) if you want the space back — note that
`:PlugClean` will keep them only while declarations still reference them, so
run it after removing any declaration.

## First 15 minutes

- `i` enters Insert mode; `<Esc>` returns to Normal mode.
- `<C-s>` saves and `<C-q>` quits the current window.
- `<Space>` opens which-key. Start with `<Space>f` (files), `<Space>b`
  (buffers), `<Space>s` (search), `<Space>w` (windows), `<Space>j` (CoC/LSP),
  and `<Space>g` (Git).
- In Insert mode, `<Tab>` advances CoC completion; `<S-Tab>` goes back;
  `<C-Space>` requests completion; `<CR>` confirms it. Copilot is disabled by
  default; it now stays unloaded until you run `:Copilot setup` (or any
  `:Copilot` command), so no agent is spawned at startup.
- `<C-h>/<C-j>/<C-k>/<C-l>` navigate windows in Normal mode. In a terminal,
  the same keys leave terminal mode and navigate.
- `:RunFile` or `<Space>a` then `r` compiles/runs supported filetypes.
  Use `:verbose imap <Tab>` when completion behavior is surprising.
- `\gb` runs `:Git blame` (fugitive); `<Space>g` then `b` does the same.
- `vim-illuminate` is configured through `require('illuminate').configure()` in
  `lua/config/plugin_settings.lua`: providers `{ 'lsp', 'regex' }` (CoC is not a
  `vim.lsp` client, so the regex provider is what actually highlights here),
  300 ms delay, minimum 2 matches, and no highlighting above 2000 lines.
- `zz` is stock center-cursor (it no longer inserts or jumps to a `<++>`
  placeholder). In Normal mode `,.` jumps to the next `<++>` marker, deletes it
  and leaves the cursor there; in Insert mode the `,.` abbreviation inserts a new
  marker.
- `vim-illuminate` paints `IlluminatedWordText`/`Read`/`Write`, which this config
  sets to `undercurl`; on Neovim 0.12 its regex provider also emits a harmless
  `vim.region is deprecated` notice (upstream, not patched here).
- Markdown preview is available after opening a Markdown buffer: `:MarkdownPreview`
  or `<Space>a` then `m`. Markdown trailing spaces are preserved for hard breaks;
  other filetypes have trailing whitespace trimmed on save.

### For Python Debugger (via `vimspector`)
- [ ] Install `debugpy` (`pip`)

### Config `Python` path
- [ ] Well, make sure you have python
- [ ] See `_machine_specific.lua`

### setup copilot
Copilot is lazily loaded (`on = 'Copilot'`), so no agent is spawned at startup.
Run `:Copilot setup` (which loads the plugin) and activate the device.

#### vim-surround
To add surround (`string` -> `"string"`):
```
string
```
press: `yskw'`:
```
'string'
```

To change surround
```
'string'
```
press: `cs'"`:
```
"string"
```

<img alt="Gif" src="https://two-wrongs.com/image/surround_vim.gif" width="60%" />

#### vim-subversive
New operator: `s`:

You can execute `s<motion>` to substitute the text object provided by the motion with the contents of the default register (or an explicit register if provided). For example, you could execute `skw` to replace the current word under the cursor with the current yank, or `skp` to replace the paragraph, etc.
