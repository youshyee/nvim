-- Fast pure-LuaJIT indentation auto-detector (replaces vim-sleuth's startup/open overhead).
-- Respects Neovim's native .editorconfig and Vim modelines; :Sleuth remains
-- available on demand if heuristic neighbor-file guessing is ever needed.
local indent_group = vim.api.nvim_create_augroup('youshyee_indent', { clear = true })

local SKIP_FILETYPES = {
  [''] = true,
  text = true,
  markdown = true,
  help = true,
  gitcommit = true,
  gitrebase = true,
  diff = true,
  qf = true,
  make = true,
  gitconfig = true,
}

local function has_indent_modeline(buf, line_count)
  if not vim.o.modeline then
    return false
  end
  local n = math.min(5, line_count)
  local head = vim.api.nvim_buf_get_lines(buf, 0, n, false)
  local tail = line_count > n and vim.api.nvim_buf_get_lines(buf, math.max(n, line_count - n), line_count, false) or {}
  for _, lines in ipairs({ head, tail }) do
    for _, line in ipairs(lines) do
      if (line:find('vim:', 1, true) or line:find('ex:', 1, true))
          and (line:match('[%s:](n?o?e?t)[%s:]')
            or line:match('[%s:]expandtab[%s:]')
            or line:match('[%s:]noexpandtab[%s:]')
            or line:match('[%s:]sw=%d+')
            or line:match('[%s:]shiftwidth=%d+')
            or line:match('[%s:]ts=%d+')
            or line:match('[%s:]tabstop=%d+')) then
        return true
      end
    end
  end
  return false
end

local function detect_indent(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local bo = vim.bo[buf]
  if not bo.modifiable or bo.buftype ~= '' or bo.binary or vim.b[buf].large_file then
    return
  end
  if SKIP_FILETYPES[bo.filetype] then
    return
  end
  local ec = vim.b[buf].editorconfig
  if type(ec) == 'table' and (ec.indent_style ~= nil or ec.indent_size ~= nil) then
    return
  end

  local line_count = vim.api.nvim_buf_line_count(buf)
  if has_indent_modeline(buf, line_count) then
    return
  end

  local lines = vim.api.nvim_buf_get_lines(buf, 0, math.min(256, line_count), false)
  local tabs, spaces = 0, 0
  local widths = { [2] = 0, [4] = 0, [8] = 0 }
  local prev_indent = 0
  local samples = 0

  for _, line in ipairs(lines) do
    local first = line:byte(1)
    if first ~= nil then
      if first == 9 then -- '\t'
        tabs = tabs + 1
        samples = samples + 1
        prev_indent = 0
      elseif not line:match('^%s*$') and not line:match('^%s*%*') then
        local lead = line:match('^ +')
        local indent = lead and #lead or 0
        if indent >= 2 then
          spaces = spaces + 1
        end
        local delta = indent - prev_indent
        if delta == 2 or delta == 4 or delta == 8 then
          widths[delta] = widths[delta] + 1
          samples = samples + 1
        elseif indent == 2 or indent == 4 or indent == 8 then
          -- Count top-level block indentation when prev_indent was 0 or jumped back.
          if prev_indent == 0 then
            widths[indent] = widths[indent] + 1
            samples = samples + 1
          end
        end
        prev_indent = indent
      end
      if samples >= 32 then
        break
      end
    end
  end

  if tabs > spaces and tabs >= 2 then
    bo.expandtab = false
    bo.shiftwidth = 0
    return
  end

  if spaces >= 2 then
    local best_w, best_count = nil, 0
    -- Prefer smaller width on an exact tie (matches vim-sleuth behavior).
    for _, w in ipairs({ 2, 4, 8 }) do
      if widths[w] > best_count then
        best_w = w
        best_count = widths[w]
      end
    end
    if best_w then
      bo.expandtab = true
      bo.shiftwidth = best_w
      bo.tabstop = best_w
      bo.softtabstop = -1
    end
  end
end

vim.api.nvim_create_autocmd('BufReadPre', {
  group = indent_group,
  callback = function(args)
    vim.b[args.buf].youshyee_indent_pending = true
  end,
})

vim.api.nvim_create_autocmd('BufWinEnter', {
  group = indent_group,
  callback = function(args)
    local buf = args.buf
    if not vim.api.nvim_buf_is_valid(buf) or not vim.b[buf].youshyee_indent_pending then
      return
    end
    vim.b[buf].youshyee_indent_pending = nil
    detect_indent(buf)
  end,
})
