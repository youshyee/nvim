-- Default machine-specific Neovim settings.
-- Neovim supports the Python 3 provider only. Leave it unset when Python
-- is unavailable; :checkhealth will then report the missing provider.
local python3 = vim.fn.exepath('python3')
if python3 ~= '' then vim.g.python3_host_prog = python3 end
vim.g.mkdp_browser = 'chromium'
