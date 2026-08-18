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

The generated `_machine_specific.lua` file is the place for machine-dependent
settings such as the Python 3 provider and Markdown browser. Do not hard-code
those paths in the shared Lua modules.

Run `bash tests/run.sh` after configuration changes to execute the headless
smoke tests.

## First 15 minutes

- `i` enters Insert mode; `<Esc>` returns to Normal mode.
- `<C-s>` saves and `<C-q>` quits the current window.
- `<Space>` opens which-key. Start with `<Space>f` (files), `<Space>b`
  (buffers), `<Space>s` (search), `<Space>w` (windows), `<Space>j` (CoC/LSP),
  and `<Space>g` (Git).
- In Insert mode, `<Tab>` advances CoC completion; `<S-Tab>` goes back;
  `<C-Space>` requests completion; `<CR>` confirms it. Copilot is disabled by
  default for predictable completion; enable it explicitly if you want it.
- `<C-h>/<C-j>/<C-k>/<C-l>` navigate windows in Normal mode. In a terminal,
  use the same keys to leave terminal mode and navigate.
- `:RunFile` or `<Space>a` then `r` compiles/runs supported filetypes.
  Use `:verbose imap <Tab>` when completion behavior is surprising.
- Markdown preview is available after opening a Markdown buffer: `:MarkdownPreview`
  or `<Space>a` then `m`. Markdown trailing spaces are preserved for hard breaks;
  other filetypes have trailing whitespace trimmed on save.

### For Python Debugger (via `vimspector`)
- [ ] Install `debugpy` (`pip`)

### Config `Python` path
- [ ] Well, make sure you have python
- [ ] See `_machine_specific.lua`

### setup copilot
run `:Copilot setup` and activate the device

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
