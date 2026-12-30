-- Converts the selected PowerShell command to splatting. Parsing and validation
-- live in splat_ast.ps1, because only the real parser can tell what is safe to
-- rewrite. Anything it cannot prove safe is rejected with the buffer untouched.
-- Set vim.g.powershell_splat_shell to choose the executable.

local M = {}

local script

local function read_script()
  if not script then
    local dir = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))
    script = table.concat(vim.fn.readfile(dir .. "/splat_ast.ps1"), "\n")
  end
  return script
end

-- Tries to spawn rather than using executable(), which returns 0 for the
-- app execution alias of a Microsoft Store install of pwsh.
local function parse(stdin, on_exit)
  local options = { stdin = stdin, text = true, timeout = 15000 }
  for _, shell in ipairs({ vim.g.powershell_splat_shell or "powershell.exe", "pwsh" }) do
    local command = { shell, "-NoLogo", "-NoProfile", "-NonInteractive", "-Command", read_script() }
    if pcall(vim.system, command, options, on_exit) then
      return true
    end
  end
  return false
end

-- Must run while visual mode is active: '< and '> are only set on leaving it.
local function selection()
  local mode = vim.fn.mode()
  if mode ~= "v" and mode ~= "V" then
    return nil
  end
  local region = vim.fn.getregionpos(vim.fn.getpos("v"), vim.fn.getpos("."), {
    type = mode,
    exclusive = vim.o.selection == "exclusive",
  })
  local first, last = region[1][1], region[#region][2]
  return { start_row = first[2] - 1, start_col = first[3] - 1, end_row = last[2] - 1, end_col = last[3] }
end

local function byte_offset(lines, row, col)
  local offset = col
  for i = 1, row do
    offset = offset + #lines[i] + 1
  end
  return offset
end

local function position(lines, offset)
  for row, line in ipairs(lines) do
    if offset <= #line then
      return row - 1, offset
    end
    offset = offset - #line - 1
  end
end

local function warn(message)
  vim.notify(message, vim.log.levels.WARN, { title = "PowerShell splatting" })
end

local function apply(buf, tick, lines, text, result)
  if not vim.api.nvim_buf_is_valid(buf) or vim.api.nvim_buf_get_changedtick(buf) ~= tick then
    return warn("The buffer changed while parsing, so nothing was applied.")
  end
  local start_row, start_col = position(lines, vim.str_byteindex(text, "utf-16", result.start))
  local end_row, end_col = position(lines, vim.str_byteindex(text, "utf-16", result.finish))
  local replacement = vim.split(result.text, "\n", { plain = true })
  -- One call, so one undo step.
  vim.api.nvim_buf_set_text(buf, start_row, start_col, end_row, end_col, replacement)
end

---@param opts? { on_done?: fun() } on_done runs once the edit or rejection is finished
function M.to_splat(opts)
  local on_done = opts and opts.on_done or function() end
  local range = selection()
  -- Parsing is async, so leave visual mode now rather than when it finishes.
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)

  local function reject(message)
    warn(message)
    on_done()
  end

  if vim.bo.filetype ~= "ps1" then
    return reject("Only available in PowerShell buffers.")
  elseif not range then
    return reject("Select the command characterwise or linewise.")
  end

  local buf = vim.api.nvim_get_current_buf()
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local text = table.concat(lines, "\n")
  local function utf16_offset(row, col)
    local byte = math.min(byte_offset(lines, row, col), #text)
    return vim.str_utfindex(text:sub(1, byte), "utf-16")
  end
  local header = utf16_offset(range.start_row, range.start_col) .. " " .. utf16_offset(range.end_row, range.end_col)

  local started = parse(
    header .. "\n" .. text,
    vim.schedule_wrap(function(process)
      local ok, result = pcall(vim.json.decode, process.stdout or "")
      if not ok or type(result) ~= "table" then
        return reject("The PowerShell parser failed: " .. (process.stderr or ""))
      elseif not result.ok then
        return reject(result.message)
      end
      apply(buf, tick, lines, text, result)
      on_done()
    end)
  )
  if not started then
    reject("No PowerShell executable found.")
  end
end

return M
