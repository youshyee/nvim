
" ===
" === gpt.vim
" ===
"

lua <<EOF
-- chat gpt
require("gpt").setup({
      api_key = os.getenv("MODELSCOPE_API_KEY"),
      ali_api_key = os.getenv("ALI_API_KEY"),
    })
  opts = { silent = true, noremap = true }

--
vim.api.nvim_create_user_command(
    'QwenPrompt',
    function()
        require('gpt').prompt()
    end,
    { desc = 'Runs Qwen3 with prompt' }
)
vim.api.nvim_create_user_command(
    'QwenThinkPrompt',
    function()
        require('gpt').promptthink()
    end,
    { desc = 'Runs Qwen3 think with prompt' }
)
vim.api.nvim_create_user_command(
    'QwenCodePrompt',
    function()
        require('gpt').promptcode()
    end,
    { desc = 'Runs Qwen3 Coder with prompt' }
)
-- -- VISUAL WITH PROMPT
vim.keymap.set('v', '<C-g>p', require('gpt').visual_prompt, {
  silent = false,
  noremap = true,
  desc = "Visual Prompt with Qwen3"
})
vim.keymap.set('v', '<C-g>P', require('gpt').visual_prompt_think, {
  silent = false,
  noremap = true,
  desc = "Visual Prompt with Qwen3 Thinking"
})

-- Predefined Visual Prompts
  -- translation
vim.keymap.set('v', '<C-g>t', require('gpt').visual_translate, {
  silent = true,
  noremap = true,
  desc = "EN to CN trans or vice versa"
})
-- prompt refine
vim.keymap.set('v', '<C-g>m', require('gpt').visual_promptengineer, {
  silent = true,
  noremap = true,
  desc = "Model prompt refine"
})

-- grammar correction
vim.keymap.set('v', '<C-g>g', require('gpt').visual_grammar, {
  silent = true,
  noremap = true,
  desc = "Grammar Correction"
})

-- content refine
vim.keymap.set('v', '<C-g>r', require('gpt').visual_content_refine, {
  silent = true,
  noremap = true,
  desc = "Content refine in CN"
})

-- paper refine
vim.keymap.set('v', '<C-g>R', require('gpt').visual_paper_refine, {
  silent = true,
  noremap = true,
  desc = "Acdamic paper refine in EN"
})

-- code refine
vim.keymap.set('v', '<C-g>c', require('gpt').visual_code_refine, {
  silent = true,
  noremap = true,
  desc = "code refine in CN"
})

vim.keymap.set('v', '<C-g>C', require('gpt').visual_code_refine_think, {
  silent = true,
  noremap = true,
  desc = "code refine in CN"
})

-- code explain
vim.keymap.set('v', '<C-g>k', require('gpt').visual_code_explain, {
  silent = true,
  noremap = true,
  desc = "code explain in CN"
})

-- EOF
