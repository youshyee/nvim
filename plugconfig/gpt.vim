
" ===
" === gpt.vim
" ===
"

lua <<EOF
-- chat gpt
require("gpt").setup({
      api_key = os.getenv("ARK_API_KEY"),
    })
  opts = { silent = true, noremap = true }

-- VISUAL WITH PROMPT
-- ds3 select line with instructions
  vim.keymap.set('v', '<C-g>p', require('gpt').visual_prompt, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
  -- r1 selectline  with instructions
  vim.keymap.set('v', '<C-g>P', require('gpt').visual_promptdsr1, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })

-- VISUAL NO PROMPT
-- ds3 rewrite this line
  vim.keymap.set('v', '<C-g>r', require('gpt').visual_optimize, {
    silent = true,
    noremap = true,
    desc = "[G]pt [R]ewrite"
  })
  -- ds3 optimize code
  vim.keymap.set('v', '<C-g>c', require('gpt').visual_code, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
  -- ds3 explain the code
  vim.keymap.set('v', '<C-g>k', require('gpt').visual_code_explain, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
  -- r1 optimize code
  vim.keymap.set('v', '<C-g>C', require('gpt').visual_coder1, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
  -- ds3 translate
  vim.keymap.set('v', '<C-g>t', require('gpt').visual_translate, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })

  -- ds3 translate
  vim.keymap.set('v', '<C-g>m', require('gpt').visual_promptengineer, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
  -- English academic rewrite
  vim.keymap.set('v', '<C-g>w', require('gpt').visual_rewrite, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
  -- Doubao english gammar check
  vim.keymap.set('v', '<C-g>g', require('gpt').visual_grammarcheck, {
    silent = false,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })


  -- NORMAL Mode PROMPT
  vim.keymap.set('n', '<C-g>p', require('gpt').promptds3, {
    silent = true,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
  vim.keymap.set('n', '<C-g>P', require('gpt').promptdsr1, {
    silent = true,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })

  -- vim.keymap.set('n', '<C-g>c', require('gpt').cancel, {
  --   silent = true,
  --   noremap = true,
  --   desc = "[G]pt [C]ancel"
  -- })


  -- INSERT Mode PROMPT
  vim.keymap.set('i', '<C-g>p', require('gpt').promptds3, {
    silent = true,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
  vim.keymap.set('i', '<C-g>P', require('gpt').promptdsr1, {
    silent = true,
    noremap = true,
    desc = "[G]pt [P]rompt"
  })
EOF
