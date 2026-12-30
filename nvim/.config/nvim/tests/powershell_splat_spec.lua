-- From the config directory:
-- nvim --headless -u NONE -c "set rtp+=.,$LOCALAPPDATA/nvim-data/lazy/plenary.nvim" -c "runtime plugin/plenary.vim" -c "PlenaryBustedFile tests/powershell_splat_spec.lua"

-- Runs the refactor through a real visual selection and returns the buffer.
local function run(lines, keys, opts)
  opts = opts or {}
  vim.cmd.enew({ bang = true })
  vim.bo.filetype = "ps1"
  vim.bo.fileformat = opts.fileformat or "unix"
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)

  local done, messages = false, {}
  local notify = vim.notify
  vim.notify = function(message)
    table.insert(messages, message)
  end
  _G.splat_test_done = function()
    done = true
  end
  local command = "<Cmd>lua require('utils.powershell.splat').to_splat({ on_done = _G.splat_test_done })<CR>"
  vim.api.nvim_feedkeys(vim.keycode(keys .. command), "mtx", false)
  if opts.while_parsing then
    opts.while_parsing()
  end
  vim.wait(15000, function()
    return done
  end, 10)
  vim.notify = notify
  assert(done, "timed out")
  return vim.api.nvim_buf_get_lines(0, 0, -1, false), messages
end

local function converts(lines, keys, expected)
  local actual = run(lines, keys)
  assert.are.same(expected, actual)
end

local function rejects(lines, keys, pattern)
  local actual, messages = run(lines, keys)
  assert.are.same(lines, actual)
  assert.are.equal(1, #messages)
  if pattern then
    assert.is_truthy(messages[1]:find(pattern), messages[1])
  end
end

for _, shell in ipairs({ "powershell.exe", "pwsh" }) do
  describe("splat with " .. shell, function()
    before_each(function()
      vim.g.powershell_splat_shell = shell
    end)

    it("matches the example in the plan", function()
      local actual = run({ "Get-ADUser -Identity $Username -Properties Name,EmailAddress" }, "V")
      assert.are.same({
        "$Params = @{",
        "    Identity   = $Username",
        "    Properties = 'Name', 'EmailAddress'",
        "}",
        "",
        "Get-ADUser @Params",
      }, actual)
    end)

    it("handles non-ASCII text around the selection", function()
      local actual = run({ "# héllo 𝒳", "Get-Thing -Name 'ünï𝒳'", "# end" }, "jV")
      assert.are.same({
        "# héllo 𝒳",
        "$Params = @{",
        "    Name = 'ünï𝒳'",
        "}",
        "",
        "Get-Thing @Params",
        "# end",
      }, actual)
    end)
  end)
end

describe("splat", function()
  before_each(function()
    vim.g.powershell_splat_shell = nil
  end)

  it("keeps strings, variables, numbers and constants verbatim", function()
    converts({ [[Set-Thing -A 'x y' -B "v $n" -C $v -D 5 -E 1.5 -F $true -G $null -H $o.Name -I bare]] }, "V", {
      "$Params = @{",
      "    A = 'x y'",
      '    B = "v $n"',
      "    C = $v",
      "    D = 5",
      "    E = 1.5",
      "    F = $true",
      "    G = $null",
      "    H = $o.Name",
      "    I = 'bare'",
      "}",
      "",
      "Set-Thing @Params",
    })
  end)

  it("converts switches, including explicit values", function()
    converts({ "Set-Thing -Verbose -WhatIf:$false -Name:value" }, "V", {
      "$Params = @{",
      "    Verbose = $true",
      "    WhatIf  = $false",
      "    Name    = 'value'",
      "}",
      "",
      "Set-Thing @Params",
    })
  end)

  it("removes backtick continuations", function()
    converts({ "Get-Thing `", "    -Name 'a' `", "    -Id 1" }, "VG", {
      "$Params = @{",
      "    Name = 'a'",
      "    Id   = 1",
      "}",
      "",
      "Get-Thing @Params",
    })
  end)

  it("keeps arrays, scriptblocks, parentheses and hashtables intact", function()
    converts({ "Get-Thing -A @(1, 2) -B { $_.X -gt (1 + 2) } -C (Get-Y -Z 1) -D @{ K = 'v'; L = @{ M = 1 } } -E 1,$x" }, "V", {
      "$Params = @{",
      "    A = @(1, 2)",
      "    B = { $_.X -gt (1 + 2) }",
      "    C = (Get-Y -Z 1)",
      "    D = @{ K = 'v'; L = @{ M = 1 } }",
      "    E = 1, $x",
      "}",
      "",
      "Get-Thing @Params",
    })
  end)

  it("keeps multiline values verbatim", function()
    converts({ "Get-Thing -Filter {", "    $_.Name", "} -Id 1" }, "VG", {
      "$Params = @{",
      "    Filter = {",
      "    $_.Name",
      "}",
      "    Id     = 1",
      "}",
      "",
      "Get-Thing @Params",
    })
  end)

  it("does not treat quoted text as a parameter", function()
    converts({ [[Get-Thing -Name "-NotAParameter"]] }, "V", {
      "$Params = @{",
      '    Name = "-NotAParameter"',
      "}",
      "",
      "Get-Thing @Params",
    })
  end)

  it("keeps trailing comments, assignments, pipelines and redirections", function()
    converts({ "$x = Get-Thing -Id 1 2>$null | Sort-Object Name # why" }, "V", {
      "$Params = @{",
      "    Id = 1",
      "}",
      "",
      "$x = Get-Thing @Params 2>$null | Sort-Object Name # why",
    })
  end)

  it("splats a command that receives pipeline input", function()
    converts({ "$users |", "    Set-Thing -Enabled $false" }, "VG", {
      "$Params = @{",
      "    Enabled = $false",
      "}",
      "",
      "$users |",
      "    Set-Thing @Params",
    })
  end)

  it("accepts a characterwise selection of one pipeline command", function()
    converts({ "Get-A -X 1 | Get-B -Y 2" }, "vt|", {
      "$Params = @{",
      "    X = 1",
      "}",
      "",
      "Get-A @Params | Get-B -Y 2",
    })
  end)

  it("preserves indentation and surrounding lines", function()
    converts({ "if ($a) {", "    Get-Thing -Id 1", "}" }, "jV", {
      "if ($a) {",
      "    $Params = @{",
      "        Id = 1",
      "    }",
      "",
      "    Get-Thing @Params",
      "}",
    })
  end)

  it("avoids variable names already in use", function()
    local lines = { "$params = 1; $PARAMS2 = 2", "Get-Thing -Id 1" }
    converts(lines, "jV", {
      lines[1],
      "$Params3 = @{",
      "    Id = 1",
      "}",
      "",
      "Get-Thing @Params3",
    })
  end)

  it("ignores syntax errors elsewhere in the buffer", function()
    local actual = run({ "Get-Thing -Id 1", "if (" }, "V")
    assert.are.equal("Get-Thing @Params", actual[5])
  end)

  it("handles dos fileformat", function()
    local actual = run({ "Get-Thing -Id 1", "" }, "V", { fileformat = "dos" })
    assert.are.equal("Get-Thing @Params", actual[5])
    assert.are.equal("dos", vim.bo.fileformat)
  end)

  it("undoes in one step", function()
    local lines = { "Get-Thing -Id 1" }
    run(lines, "V")
    vim.cmd.undo()
    assert.are.same(lines, vim.api.nvim_buf_get_lines(0, 0, -1, false))
  end)

  it("aborts if the buffer changes while parsing", function()
    local actual, messages = run({ "Get-Thing -Id 1" }, "V", {
      while_parsing = function()
        vim.api.nvim_buf_set_lines(0, -1, -1, false, { "# added" })
      end,
    })
    assert.are.same({ "Get-Thing -Id 1", "# added" }, actual)
    assert.is_truthy(messages[1]:find("changed"))
  end)

  it("rejects positional arguments", function()
    rejects({ "Get-Thing foo -Id 1" }, "V", "Positional")
  end)

  it("rejects a value after a known switch", function()
    rejects({ "Remove-Thing -Force $path" }, "V", "switch")
  end)

  it("rejects invalid syntax", function()
    rejects({ "Get-Thing -Id (1" }, "V", "Syntax error")
  end)

  it("rejects partial selections", function()
    rejects({ "Get-Thing -Id 1 -Name x" }, "vee", "complete command")
    rejects({ "Get-Thing -Id 'a b'" }, "f'lve", "complete command")
  end)

  it("rejects several commands", function()
    rejects({ "Get-A -X 1", "Get-B -Y 2" }, "Vj", "complete command")
    rejects({ "Get-A -X 1 | Get-B -Y 2" }, "V", "several")
  end)

  it("rejects commands that cannot be splatted safely", function()
    rejects({ "Get-Thing" }, "V", "no named parameters")
    rejects({ "Get-Thing -Id 1 @existing" }, "V", "Positional")
    rejects({ "Get-Thing -Id @existing" }, "V", "already splatted")
    rejects({ "& $tool -Id 1" }, "V", "by name")
    rejects({ "robocopy.exe -Id 1" }, "V", "native")
    rejects({ "Get-Thing -Id 1 -Id 2" }, "V", "twice")
    rejects({ "Get-Thing -Id 007" }, "V", "number")
    rejects({ "Get-Thing <# why #> -Id 1" }, "V", "comment")
    rejects({ "$x | Get-Thing -Id $_" }, "V", "pipeline")
  end)

  it("rejects commands that cannot be moved after", function()
    rejects({ "if (Get-Thing -Id 1) { }" }, "fGvt)", "larger expression")
    rejects({ "Get-A; Get-Thing -Id 1" }, "fTbbvg_", "own line")
  end)

  it("does nothing outside PowerShell buffers", function()
    vim.cmd.enew({ bang = true })
    vim.bo.filetype = "lua"
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Get-Thing -Id 1" })
    local notify, seen = vim.notify, nil
    vim.notify = function(message)
      seen = message
    end
    vim.api.nvim_feedkeys(vim.keycode("V<Cmd>lua require('utils.powershell.splat').to_splat()<CR>"), "mtx", false)
    vim.notify = notify
    assert.is_truthy(seen:find("Only available"))
    assert.are.same({ "Get-Thing -Id 1" }, vim.api.nvim_buf_get_lines(0, 0, -1, false))
  end)
end)
