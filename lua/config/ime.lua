-- Pure-Lua async IME switcher using fcitx5-remote / fcitx-remote.
-- Replaces the legacy Python-provider fcitx.vim without spawning a Python host.
if vim.env.SSH_TTY then
  return
end

local has_display = (vim.env.DISPLAY and vim.env.DISPLAY ~= '')
  or (vim.env.WAYLAND_DISPLAY and vim.env.WAYLAND_DISPLAY ~= '')
if not has_display then
  return
end

local remote
if vim.fn.executable('fcitx5-remote') == 1 then
  remote = 'fcitx5-remote'
elseif vim.fn.executable('fcitx-remote') == 1 then
  remote = 'fcitx-remote'
else
  return
end

local ime_group = vim.api.nvim_create_augroup('youshyee_ime', { clear = true })

vim.api.nvim_create_autocmd('InsertLeave', {
  group = ime_group,
  callback = function(args)
    local buf = args.buf
    vim.system({ remote }, { text = true }, function(res)
      local active = res.code == 0 and res.stdout and vim.trim(res.stdout) == '2'
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(buf) then
          vim.b[buf].ime_was_active = active
        end
        if active and not vim.api.nvim_get_mode().mode:match('^i') then
          vim.system({ remote, '-c' })
        end
      end)
    end)
  end,
})

vim.api.nvim_create_autocmd('InsertEnter', {
  group = ime_group,
  callback = function(args)
    local buf = args.buf
    if vim.b[buf].ime_was_active then
      vim.system({ remote, '-o' })
    end
  end,
})
