return {
  "saghen/blink.cmp",
  -- minuet-ai.nvim (local LLM completion source) is configured entirely in
  -- plugins/minuet.lua — it used to also be set up here with a conflicting
  -- provider/endpoint, and only one of the two configs was ever actually
  -- applied. Keep this file focused on the core completion pipeline.
  dependencies = {
    "saghen/blink.lib",
    "rafamadriz/friendly-snippets",
  },

  build = function()
    require("blink.cmp").build():pwait()
  end,

  ---@module 'blink.cmp'
  ---@type blink.cmp.Config
  opts = {
    -- LazyVim's copilot extra turns off copilot.lua's own accept key on
    -- purpose, expecting blink.cmp's <Tab> to call its "ai_accept" action
    -- instead — but nothing was wiring that in, so Copilot's ghost-text
    -- suggestions (e.g. the context-aware "for t in things:" VSCode shows —
    -- that's Copilot, not the LSP or the generic `for` snippet) had no key
    -- to accept them at all.
    --
    -- Overriding a key here replaces the whole preset entry for that key
    -- (not merged), so pull super-tab's own <Tab> logic back in explicitly,
    -- then fall through to Copilot, then LuaSnip's jump, then a real <Tab>.
    keymap = {
      preset = "super-tab",
      ["<Tab>"] = {
        require("blink.cmp.keymap.presets").get("super-tab")["<Tab>"][1],
        LazyVim.cmp.map({ "ai_accept" }),
        "snippet_forward",
        "fallback",
      },
      -- super-tab only accepts on <Tab> — Enter falls through to a plain
      -- newline. VSCode accepts on Enter too, so wire the same chain here.
      ["<CR>"] = { "accept", LazyVim.cmp.map({ "ai_accept" }), "fallback" },
    },

    -- Allow disabling the completion popup per-buffer (`:lua vim.b.completion = false`)
    -- or globally (`vim.g.completion = false`).
    enabled = function()
      return vim.g.completion ~= false and vim.b.completion ~= false
    end,

    completion = {
      documentation = {
        auto_show = false,
      },
    },

    -- blink.cmp penalizes snippets by default (global -3, plus -1 on the
    -- provider) while boosting LSP by +3 — so a plain LSP keyword like
    -- "for" always outranks the "for" snippet on a tied fuzzy match, and
    -- <Tab> silently accepts the keyword instead of expanding the snippet.
    -- Flip that so exact snippet triggers (for/if/def/etc.) win.
    snippets = {
      score_offset = 0,
    },

    sources = {
      -- Leet mode (vim.g.leetmode) drops the AI source while keeping the LSP
      -- popup; toggle it with <leader>ul or :LeetMode (see keymaps.lua).
      default = function()
        local srcs = { "lsp", "path", "snippets", "buffer" }
        if not vim.g.leetmode then
          -- table.insert(srcs, "minuet") -- enable for local LLM completion
        end
        return srcs
      end,

      providers = {
        snippets = {
          score_offset = 5, -- outrank the equivalent bare LSP keyword

          -- ...but only once there is a keyword to rank against. After a
          -- trigger character like `.` the fuzzy query is empty, so every
          -- item ties on match score and ordering falls entirely to
          -- score_offset — floating all 77 friendly-snippets python snippets
          -- (#, ##, #cell, #env, __, as, ...) above every LSP member
          -- completion. Member access can never want a snippet, so drop the
          -- provider entirely in that context, and require two characters
          -- before snippets compete at all.
          min_keyword_length = 2,
          should_show_items = function(ctx)
            return ctx.trigger.initial_kind ~= "trigger_character"
          end,
        },
      },

      -- minuet provider entry is added in plugins/minuet.lua
    },

    fuzzy = {
      implementation = "rust",
    },
  },
}
