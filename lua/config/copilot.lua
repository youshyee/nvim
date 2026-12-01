-- Copilot via copilot.lua (replaces github/copilot.vim).
--
-- Why the old setup never showed suggestions: copilot.vim was declared with
-- `on = 'Copilot'`, so `plugin/copilot.vim` was only sourced when a `:Copilot*`
-- command ran. Every request for ghost text is driven by autocmds installed by
-- that file (InsertEnter, CursorMovedI, CompleteChanged) and by
-- `autocmd VimEnter * call copilot#Init()`, which starts the agent. Deferred
-- past startup, the VimEnter autocmd could never fire again, so the agent was
-- never started (measured: `g:loaded_copilot` == 1 and `copilot#Enabled()` true
-- after a manual `plug#load`, yet no language-server process appeared). On top
-- of that `g:copilot_enabled = false` disabled it globally.
--
-- copilot.lua drives ghost text from its own LSP client, so `auto_trigger`
-- works without any VimEnter hook. The `binary` server (the default) ships a
-- native Copilot Language Server downloaded once into
-- `stdpath("data")/copilot.lua/lsp`, which also avoids copilot.vim's Node 22+
-- CommonJS/ESM landmine (this machine runs node 26).
require('copilot').setup({
-- The panel is disabled, but its *defaults* still name <M-CR> as its `open` key,
  -- and copilot.lua's keymap validator compares that value against the action
  -- name, so it reports a bogus "Duplicate keymap 0:i:<M-CR>" against the
  -- accept key above. Unsetting the panel's open key silences it.
  panel = { enabled = false, keymap = { open = false } },
  suggestion = {
    enabled = true,
    auto_trigger = true,
    keymap = {
      accept = '<M-CR>',
      -- <M-l> is EasyMotion/insert-mode window movement here; Copilot only
      -- needs an accept key.
      next = false,
      prev = false,
      dismiss = false,
    },
  },
  -- Same opt-outs as copilot.vim had: prose formats and CSVs.
  filetypes = { markdown = false, tex = false, csv = false },
})
