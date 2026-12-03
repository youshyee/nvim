-- Keep CoC's Tab mapping and use Alt-Enter to accept inline suggestions.
vim.g.copilot_no_maps = true
vim.g.copilot_filetypes = { markdown = false, tex = false, csv = false }

vim.keymap.set('i', '<M-CR>', 'copilot#Accept("")', {
  expr = true,
  replace_keycodes = false,
  silent = true,
})
