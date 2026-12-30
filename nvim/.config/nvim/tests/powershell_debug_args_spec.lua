describe("PowerShell debug arguments", function()
  local original_input

  before_each(function()
    original_input = vim.ui.input
  end)

  after_each(function()
    vim.ui.input = original_input
  end)

  local function prompt(input)
    local result, done
    local abort = {}
    vim.ui.input = function(_, callback)
      callback(input)
    end
    local thread = coroutine.create(function()
      result = require("utils.powershell.debug_args").prompt(abort)
      done = true
    end)
    assert(coroutine.resume(thread))
    assert(vim.wait(1000, function() return done end), "argument prompt timed out")
    return result, abort
  end

  it("preserves switches and PowerShell quoting", function()
    local input = [[-Caption 'User name:' -Count 2 -Enabled:$false]]
    assert.are.same({ input }, (prompt(input)))
  end)

  it("accepts empty arguments", function()
    assert.are.same({}, (prompt("  ")))
  end)

  it("aborts on cancellation", function()
    local result, abort = prompt(nil)
    assert.are.equal(abort, result)
  end)
end)
