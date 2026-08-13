-- Markdown insert snippets.
local snippets = {
  [',n'] = '---<CR><CR>',
  [',b'] = '**** <++><Esc>F*hi',
  [',s'] = '~~~~ <++><Esc>F~hi',
  [',i'] = '** <++><Esc>F*i',
  [',d'] = '`` <++><Esc>F`i',
  [',c'] = '```<CR><++><CR>```<CR><CR><++><Esc>4kA',
  [',m'] = '- [ ]',
  [',p'] = '![](<++>) <++><Esc>F[a',
  [',a'] = '[](<++>) <++><Esc>F[a',
  [',1'] = '#<Space><CR><++><Esc>kA',
  [',2'] = '##<Space><CR><++><Esc>kA',
  [',3'] = '###<Space><CR><++><Esc>kA',
  [',4'] = '####<Space><CR><++><Esc>kA',
  [',l'] = '--------<CR>',
}
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  callback = function(args)
    for lhs, rhs in pairs(snippets) do
      vim.keymap.set('i', lhs, rhs, { buffer = args.buf })
    end
  end,
})
