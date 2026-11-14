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
4. Install `ctags` (universal-ctags) so `<Space>s T` (`:Tags`) and `<Space>s s`
   (`:BTags`) can build a tag list; without it both open an empty picker.
5. Install `xclip` for Linux/Xorg clipboard support.
6. A Nerd Font is optional but recommended for icons.

Removed plugins: `asyncrun.vim` + `asynctasks.vim` (their `:AsyncRun` bridge
raised `E519: Option not supported: noshellslash` on Neovim 0.12/Linux),
`vim-illuminate` (called the deprecated `vim.region` API on every highlight pass
and was the largest per-keystroke cost) and seven inert `plugged/` directories
that were never declared.

The generated `_machine_specific.lua` file is the place for machine-dependent
settings such as the Python 3 provider and Markdown browser. Do not hard-code
those paths in the shared Lua modules.

Run `bash tests/run.sh` after configuration changes to execute the headless
smoke tests.

## Startup

Measured on this machine (NVIM v0.12.6, headless) after removing asyncrun,
asynctasks and vim-illuminate: `nvim --headless -u init.lua +qa` takes
**65–76 ms** of internal `--startuptime` time (observed in the final runs: 66.680,
68.189, 72.915 ms; 7 interleaved pairs ranged 64.98–73.83 ms) and ≈0.074–0.076 s
of shell wall clock; opening a real `.py` file adds ≈10 ms. For scale, `-u NONE`
alone costs ≈3–4 ms internal and 0.012 s wall.

Removing those three plugins lowered the median internal total from 70.84 ms to
67.03 ms across 7 interleaved old/new pairs (a 3.8 ms delta) — below this box's
±10 ms noise, so treat it as "no measurable startup change"; the reasons for the
removal are correctness (E519 on Neovim 0.12/Linux, the deprecated `vim.region`
call), not startup time.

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
- `zz` is stock center-cursor (it no longer inserts or jumps to a `<++>`
  placeholder). In Normal mode `,.` jumps to the next `<++>` marker, deletes it
  and leaves the cursor there; in Insert mode the `,.` abbreviation inserts a new
  marker.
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
