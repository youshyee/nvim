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
   (`:BTags`) can build a tag list. When `ctags` is missing, `g:fzf_tags_command`
   is left unset and `:BTags` (which always pipes `ctags -f -` over the buffer) is
   replaced by a warning notification instead of failing with "Failed to extract
   tags". `:Tags` keeps working whenever a tags file exists — a project `tags` file
   or `&tags` — and only warns (rather than stopping at an interactive
   "Generate? (y/N)" prompt that then fails with `sh: ctags: command not found`)
   when there is no tags file to read.
5. Install `xclip` for Linux/Xorg clipboard support. With `clipboard=unnamedplus`
   and no X display, any register write (including the delete in the `,.` mapping)
   echoes `clipboard: No provider`; that is truthful environment reporting, not a
   config error.
6. A Nerd Font is optional but recommended for icons.

Removed plugins: `asyncrun.vim` + `asynctasks.vim` (their `:AsyncRun` bridge
raised `E519: Option not supported: noshellslash` on Neovim 0.12/Linux),
`vim-illuminate` (called the deprecated `vim.region` API on every highlight pass,
and the providers configured here could not work under CoC) and seven inert
`plugged/` directories that were never declared.

Removed shortcuts: the Vimscript branch mapped `\p` → `:XTabInfo` (`noremap`, so
Normal/Visual/Select/Operator-pending) for vim-xtabline. vim-xtabline was never
declared in this Lua config, so `\p` no longer exists here. Nothing working was
lost: on the Vimscript branch the command itself was already missing (`:XTabInfo`
was not defined, `E492: Not an editor command: XTabInfo`, measured with the
plugin dir removed). If xtabline is wanted back, add the repo to
`lua/config/plugins.lua` and restore the mapping.

The generated `_machine_specific.lua` file holds machine-dependent settings: the
Python 3 provider and the Markdown browser. `init.lua` copies
`default_configs/_machine_specific_default.lua` to it **once**, on the first run —
the template probes candidate interpreters (`pythonnvim`, `/usr/bin/python3`,
`exepath('python3')`) for a working `import pynvim` and writes a **static**
`python3_host_prog` pin into the generated file. That file is then sourced as-is,
so later starts do no probing at all; **delete `_machine_specific.lua` to re-run
the probe**. (Re-probing on every boot respawns one python process per start: with
`python3 -c 'import pynvim'` costing 67 ms median on its own, an interleaved A/B of
8 pairs measured 177 ms with the probe vs 68 ms with a cached pin — +109 ms,
loader cache cold or warm.) Do not hard-code those
paths in the shared Lua modules.

Run `bash tests/run.sh` after configuration changes to execute the headless
smoke tests.

## Startup & Performance

Measured on this machine (NVIM v0.12.6):
- **Startup time** (`nvim --headless -u init.lua +qa`): **~50–60 ms** (down from ~105–128 ms; >2× faster by disabling unused built-ins/polyglot `ftdetect` bloat, omitting unused `nvimlsp` airline extension, deferring `vimspector`, `vim-easymotion`, `vim-floaterm`, `vim-sleuth`, `gpt.nvim`, and filetype-scoping `vimtex`, `bullets.vim`, `vim-closetag`, `emmet-vim`).
- **Large buffer open (`:e` 5000 lines)**: **~10–15 ms** (down from ~49–56 ms) via a pure-LuaJIT indent detector (`lua/config/indent.lua`) replacing `vim-sleuth` auto-scanning, `synmaxcol=300`, `airline_highlighting_cache=1`, and a `BufReadPre`/`BufWinEnter` BigFile guard above 1.5 MB or 10,000 lines.
- **IME switching**: pure-Lua async `vim.system` hook (`lua/config/ime.lua`) replacing legacy Python-host `fcitx.vim`.
- **Daily-use enhancements (zero shortcut changes)**: native `vim.hl.on_yank`, auto-mkdir on save, surgical trailing-whitespace trim, split-preserving `:BufDelete` (`<Space>q`), `smoothscroll`, `splitkeep='screen'`, `linematch:60` diffs, `rg` `grepprg`, fixed `CompileRunGcc()` (`gcc` for C, `-std=c++17`, `-cp` for Java, CWD-independent JS/Go, Lua & Rust support), rounded CoC floats + `clangd`, and restored `\f` (`:Autoformat`), `sw`/`sudowrite`, and `<Space>gp`/`<Space>gP`.

Method and limits, so the numbers below can be trusted for what they claim: startup
figures are medians of at least 5 runs; **run-to-run noise on this box is ±10 ms**,
larger than most single-plugin costs, so anything inside that band is reported as
unmeasurable rather than as a win. Per-operation figures come from headless
`vim.loop.hrtime()` loops with a `-u NONE` control, repeated 5–7 times on a
5000-line plain-text file with the page cache warm.

Per-operation costs:

- **`:e` a 5000-line text file ≈58 ms** (7 runs: 57.5–58.9 ms, median 58.0 ms).
  The same edit under `-u NONE` takes a median **0.9 ms** (7 runs: 0.45–1.3 ms), so
  the cost comes from this configuration, not from Neovim's read path. *Which part
  of the config* is **not established**: this was not attributed to any single
  plugin, and no candidate is named here.
- **`:w` the same file ≈12 ms with `undofile`**, **≈3.6 ms without** (7 runs each:
  11.9–18.5 ms on, 3.4–4.2 ms off), so undo-file bookkeeping is the dominant part
  of a save here.
- The config's own `BufWritePre` trailing-whitespace scan (`%s/\s\+$//e`) was
  **not measurable** at this file size: 7 writes with the autocmds present gave a
  3.08 ms median, and 7 with every `BufWritePre` autocmd cleared gave 3.25 ms — a
  difference in the wrong direction and inside the noise.

Removing asyncrun, asynctasks and vim-illuminate produced **no measurable speedup**.
An earlier interleaved A/B on this box ran the same 5000-line Python buffer, 5 rounds
each: startup median 72.4 ms vs 71.5 ms before (+0.9 ms), `redraw!` 6.42 vs 6.52 ms, synthetic
CursorHold 6.4194 vs 6.4847 ms, and 100×`j`+redraw 60.62 vs 53.81 ms with overlapping
ranges. All of it sits inside this box's ±10 ms run-to-run noise. The removals are
justified by correctness (`E519` on Neovim 0.12/Linux, the deprecated `vim.region`
call) and by dropping dead weight — not by speed.

Restoring Enter-key parity costs ~3 ms of startup: vim-eunuch is loaded eagerly
because its plugin file installs the insert-mode `<CR>` wrapper that expands a
`#!` shebang into the interpreter. Measured over 21 interleaved runs of
`nvim --headless --startuptime -u init.lua -c 'qa!'`, eager costs +3 ms wall
median (82 ms vs 79 ms) and +2.6 ms internal median (72.7 ms vs 70.1 ms).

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
  `<C-Space>` requests completion; `<CR>` confirms it. `<C-j>`/`<C-k>` step
  forward/backward through the same completion list (plain recursive aliases of
  `<C-n>`/`<C-p>`), so they keep working with or without CoC's popup; inside an
  active UltiSnips snippet the buffer-local jump maps take over instead.
  Copilot is disabled by default; it now stays unloaded until you run
  `:Copilot setup` (or any `:Copilot` command), so no agent is spawned at startup.
- Mapping timeouts now match the Vimscript branch exactly: `notimeout` +
  `ttimeout` + `ttimeoutlen=0`, with `timeoutlen=500` kept for the value which-key
  documents. The previous version of this tree had `timeout` on with
  `timeoutlen=500` and `ttimeoutlen=50`, and that was **not** invisible: once
  `timeout` is on, a lone first key of a multi-key mapping (`z` of `zz`/`zx`/`z/`/
  `z;`, `<Space>` of the leader tree) is held only `timeoutlen` ms, after which it
  is executed on its own and the mapping can no longer complete. Measured in a TUI
  on a `<++>` marker line: `z`, 1.5 s pause, `z` left the marker untouched under
  the old settings and deleted it under `notimeout` (and on the Vimscript branch).
  Consequence for the owner: multi-key mappings must be typed within `timeoutlen`
  on master too — a slow `z`…`z` always splits there — but the split now has the
  same timing as master instead of a tighter, different one.
- `<C-h>/<C-j>/<C-k>/<C-l>` navigate windows in Normal mode. In a terminal,
  the same keys leave terminal mode and navigate. Insert `<C-h>` also leaves
  Insert mode and navigates (Vimscript-branch parity); a plugin's buffer-local
  map still wins where it installs one (auto-pairs owns insert `<C-h>` as
  delete-to-pair). Insert `<C-l>` is written for parity but is owned at runtime
  by UltiSnips' snippet-expand map, exactly as on the Vimscript branch.
- Keys the Vimscript branch remapped are still remapped here, with the same
  right-hand side, in the same modes: `;` → `:`, `S` → `:w`, `Q` → `:q`,
  `U` → `:redo`, `H`/`L` → `0`/`$`, `W`/`B` → `5w`/`5b`, `K`/`J` → `5k`/`5j`
  (Normal) and block-move (Visual), `<C-r>` → `:call CompileRunGcc()`, `` ` `` → `~`,
  `n`/`N` → `nzzzv`/`Nzzzv`, `<M-1>`…`<M-9>` → `1gt`…`9gt`, and `<M-0>` → `10gt`
  (`<Bar>` is covered in the next bullet).
- `formatoptions` is left at Neovim's default **`tcqj`**, which is exactly what the
  Vimscript branch ran with: `c` (comment continuation) is **ON**, so Enter *does*
  continue a comment leader. master's `set formatoptions-=cro` was a no-op — `-=`
  is atomic and removes a flag only when every letter of the list is present, while
  `r`/`o` are absent from `tcqj` (measured: `tcqj` + `-=cro` → `tcqj`, `-=co` →
  `tcqj`, `-=cq` → `tj`). To turn it off deliberately:
  `vim.opt.formatoptions:remove('c')`.
- `<Bar>` (`|`) joins the current line with the next one without a space (`:join!`)
  in Normal, Operator-pending, Visual and Select mode, matching the Vimscript
  branch's `noremap <bar> :join!<CR>`.
- `:RunFile` or `<Space>a` then `r` compiles/runs supported filetypes.
  Use `:verbose imap <Tab>` when completion behavior is surprising.
- `\gb` runs `:Git blame` (fugitive); `<Space>g` then `b` does the same.
- `zz` jumps to the next `<++>` placeholder, deletes it and leaves the cursor
  there (so stock center-cursor is not available). In Normal mode `,.` inserts a
  new `<++>` marker at the cursor; in Insert mode the `,.` abbreviation inserts
  one.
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

Suggestions are off until you enable them for the session: `g:copilot_enabled`
is `false` and `g:copilot_no_tab_map` is `true` (Coc owns `<Tab>`), so the only
accept key is `<M-CR>` in Insert mode. `:Copilot enable` turns completions on;
`:Copilot disable` turns them off again; `:Copilot status` reports the state
("Disabled globally by :Copilot disable" when off).

The bundled agent (copilot.vim 1.38.0, `dist/language-server.js`, CommonJS:
`require(` only, no `import`) could not start on this machine: node 22+ picks a
bare `.js` file's module type from its *nearest* `package.json`, and the nearest
one above `plugged/copilot.vim/dist/` is `~/package.json`, which declares
`"type": "module"` (it belongs to `@hyperbrowser/agent`). Measured on node
26.13.0 without a marker: the agent exits 1 with `ReferenceError: require is not
defined in ES module scope` and `:Copilot status` reports "Process exited with
status 1"; with the marker, `node dist/language-server.js --stdio` stays up and
`:Copilot status` prints the enable state instead. `lua/config/plugin_settings.lua`
therefore writes `plugged/copilot.vim/dist/package.json`
(`{"type":"commonjs"}`) on startup when it is missing. That is a load fix only:
it does not sign in or enable suggestions, and deleting `~/package.json`'s
`"type"` field is not the alternative (it is there for that dependency), while
`--experimental-default-type` no longer exists in node 26.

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
