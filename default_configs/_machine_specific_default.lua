-- Default machine-specific Neovim settings.
-- init.lua copies this file to `_machine_specific.lua` and sources the copy, so
-- the interpreter probe below runs only on the first run: it rewrites the copy
-- as a static pin. A probe loop left in the copy respawned Python processes on
-- every startup; `python3 -c 'import pynvim'` alone measures 67 ms median here
-- (7 runs, vs 16 ms for `python3 -c pass`), and a steady-state pair with a cold
-- loader cache measured 171 ms vs 74 ms.
-- Only a candidate that can `import pynvim` is accepted: pinning exepath('python3')
-- blindly picks up venvs without pynvim, which makes every Insert-mode keystroke
-- raise E5108 "Failed to load python3 host" and leaves UltiSnips dead.

local machine = vim.fn.stdpath('config') .. '/_machine_specific.lua'

-- A generated (or hand-pinned) file assigns python3_host_prog itself and contains
-- none of the code below, so this guard only matters if the template is sourced directly.
if vim.g.python3_host_prog == nil then
  local found
  for _, candidate in ipairs({ 'pythonnvim', '/usr/bin/python3', vim.fn.exepath('python3') }) do
    local path = vim.fn.exepath(candidate)
    if path ~= '' then
      vim.fn.system({ path, '-c', 'import pynvim' })
      if vim.v.shell_error == 0 then
        found = path
        break
      end
    end
  end
  local lines = {
    '-- Generated once from default_configs/_machine_specific_default.lua.',
    '-- Delete this file to re-run the Python 3 interpreter probe.',
  }
  if found then
    lines[#lines + 1] = 'vim.g.python3_host_prog = ' .. string.format('%q', found)
  else
    -- Leave it unset so :checkhealth reports the missing provider, and note here
    -- why the file has no pin (the generated file is sourced, not re-probed).
    lines[#lines + 1] = '-- No interpreter with pynvim was found: python3_host_prog stays unset.'
  end
  lines[#lines + 1] = "vim.g.mkdp_browser = 'chromium'"
  vim.fn.writefile(lines, machine)
  dofile(machine)
end
