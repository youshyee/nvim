-- Default machine-specific Neovim settings.
-- Neovim supports the Python 3 provider only. Prefer the interpreter the
-- functions/which-key helpers already expect (`pythonnvim`), then the
-- distribution interpreter, then whatever `python3` resolves to on this PATH.
-- Only a candidate that can `import pynvim` is accepted: pinning
-- exepath('python3') blindly picks up venvs without pynvim, which makes every
-- Insert-mode keystroke raise E5108 "Failed to load python3 host" and leaves
-- UltiSnips dead. When nothing qualifies the option stays unset so that
-- :checkhealth reports the missing provider.
for _, candidate in ipairs({ 'pythonnvim', '/usr/bin/python3', vim.fn.exepath('python3') }) do
  local path = vim.fn.exepath(candidate)
  -- Skip unset or already-accepted candidates without breaking the loop early.
  if path ~= '' and vim.g.python3_host_prog == nil then
    vim.fn.system({ path, '-c', 'import pynvim' })
    if vim.v.shell_error == 0 then
      vim.g.python3_host_prog = path
    end
  end
end
vim.g.mkdp_browser = 'chromium'
