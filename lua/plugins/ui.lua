return {
  {
    'eldritch-theme/eldritch.nvim',
    lazy = false,
    priority = 1000,
    dependencies = { 'navarasu/onedark.nvim' },
    config = function()
      -- Keep eldritch for all UI chrome, but recolor buffer *code* with the
      -- onedark "cool" palette. Read onedark's palette module directly (pure
      -- data, no setup/side effects) and feed it into eldritch's on_highlights.
      local od = require('onedark.palette').cool

      require('eldritch').setup {
        on_highlights = function(hl)
          -- merge onto eldritch's existing group so italic styles survive;
          -- clear any link so the fg actually takes effect
          local function set(group, color)
            local h = vim.tbl_extend('force', {}, hl[group] or {})
            h.link = nil
            h.fg = color
            hl[group] = h
          end

          -- Legacy syntax groups (captures linking to these inherit for free)
          set('Comment', od.grey)
          set('String', od.green)
          set('Character', od.orange)
          set('Number', od.orange)
          set('Float', od.orange)
          set('Boolean', od.orange)
          set('Type', od.yellow)
          set('Structure', od.yellow)
          set('StorageClass', od.yellow)
          set('Typedef', od.yellow)
          set('Identifier', od.red)
          set('Macro', od.red)
          set('Special', od.red)
          set('Constant', od.cyan)
          set('PreProc', od.purple)
          set('PreCondit', od.purple)
          set('Include', od.purple)
          set('Keyword', od.purple)
          set('Define', od.purple)
          set('Exception', od.purple)
          set('Conditional', od.purple)
          set('Statement', od.purple)
          set('Label', od.purple)
          set('Function', od.blue)
          set('Title', od.cyan)
          set('Tag', od.green)
          set('Delimiter', od.light_grey)
          -- Todo has a yellow bg in eldritch; drop it so onedark's red fg reads
          hl.Todo = { fg = od.red }

          -- Treesitter captures where onedark diverges from the legacy cascade
          set('@constant', od.orange)
          set('@constant.builtin', od.orange)
          set('@function.builtin', od.cyan)
          set('@function.macro', od.cyan)
          set('@operator', od.fg)
          set('@keyword.operator', od.purple)
          set('@variable', od.fg)
          set('@variable.member', od.cyan)
          set('@property', od.cyan)
          set('@variable.parameter', od.red)
          set('@module.builtin', od.orange)
          set('@constructor', od.yellow)
          set('@string.escape', od.red)
          set('@string.regexp', od.orange)
          set('@string.documentation', od.green)
          set('@punctuation.bracket', od.light_grey)
          set('@punctuation.delimiter', od.light_grey)
          set('@punctuation.special', od.red)
          set('@type.builtin', od.orange)
          set('@label', od.red)
          set('@tag.attribute', od.yellow)
          set('@tag.delimiter', od.purple)
          set('@markup.list', od.red)
          set('@markup.list.checked', od.green)
          set('@markup.list.unchecked', od.red)
          set('@markup.link', od.blue)
          set('@comment.note', od.blue)
          set('@comment.hint', od.blue)
          set('@comment.info', od.blue)
          set('@comment.warning', od.yellow)
          set('@comment.todo', od.purple)
        end,
      }

      -- eldritch is a tokyonight fork; its statusline/winbar and mini.statusline
      -- section groups kept tokyonight's slate grays instead of the eldritch palette
      local function patch_statusline_hl()
        local set = function(group, opts) vim.api.nvim_set_hl(0, group, opts) end

        set('StatusLine', { fg = '#abb4da', bg = '#212337' })
        set('WinBar', { link = 'StatusLine' })

        set('MiniStatuslineFilename', { fg = '#abb4da', bg = '#323449' })
      end

      vim.api.nvim_create_autocmd('ColorScheme', {
        pattern = 'eldritch',
        callback = patch_statusline_hl,
      })

      vim.cmd.colorscheme 'eldritch'
    end,
  },

  -- -- onedark + eldritch bg = one dark abyss muhahahah
  -- {
  --   'navarasu/onedark.nvim',
  --   lazy = false,
  --   priority = 1000,
  --   config = function()
  --     require('onedark').setup {
  --       style = 'cool',
  --       colors = {
  --         -- eldritch.nvim backgrounds
  --         bg0 = '#212337', -- bg
  --         bg1 = '#292e42', -- bg_highlight
  --         bg2 = '#323449',
  --         bg3 = '#414868', -- terminal_black
  --         bg_d = '#171928', -- bg_dark
  --       },
  --     }
  --     require('onedark').load()
  --   end,
  -- },

  -- {
  --   'navarasu/onedark.nvim',
  --   lazy = false,
  --   priority = 1000,
  --   config = function()
  --     require('onedark').setup {
  --       style = 'cool',
  --       colors = {
  --         bg0 = '#282A36',
  --         bg1 = '#343746',
  --         bg2 = '#3a3d4d',
  --         bg3 = '#44475A',
  --         bg_d = '#21222C',
  --       },
  --     }
  --     require('onedark').load()
  --   end,
  -- },

  {
    'folke/which-key.nvim',
    event = 'VimEnter',
    ---@module 'which-key'
    ---@type wk.Opts
    ---@diagnostic disable-next-line: missing-fields
    opts = {
      delay = 0,
      icons = { mappings = vim.g.have_nerd_font },
      spec = {
        { '<leader>b', group = '[B]uffer' },
        { '<leader>B', group = '[B]uffer Tabs' },
        { '<leader>c', group = '[C]ode' },
        { '<leader>d', group = '[D]ebug' },
        { '<leader>D', group = '[D]atabase (Dadbod)' },
        { '<leader>r', group = '[R]equest (Kulala)' },
        { '<leader>s', group = '[S]earch', mode = { 'n', 'v' } },
        { '<leader>t', group = '[T]est' },
        { '<leader>h', group = 'Git [H]unk', mode = { 'n', 'v' } },
        { '\\', group = 'Toggles' },
        { 'gr', group = 'LSP Actions', mode = { 'n' } },
      },
    },
  },

  {
    'folke/todo-comments.nvim',
    event = { 'BufReadPre', 'BufNewFile' },
    dependencies = { 'nvim-lua/plenary.nvim' },
    ---@module 'todo-comments'
    ---@type TodoOptions
    ---@diagnostic disable-next-line: missing-fields
    opts = { signs = false },
  },

  {
    'folke/noice.nvim',
    event = 'VeryLazy',
    dependencies = { 'nvim-tree/nvim-web-devicons', 'MunifTanjim/nui.nvim' },
    ---@module 'noice'
    ---@type NoiceConfig
    opts = {
      notify = { enabled = false },
      lsp = {
        -- override markdown rendering so that **cmp** and other plugins use **Treesitter**
        override = {
          ['vim.lsp.util.convert_input_to_markdown_lines'] = true,
          ['vim.lsp.util.stylize_markdown'] = true,
          -- ['cmp.entry.get_documentation'] = true, -- requires hrsh7th/nvim-cmp
        },
      },
      presets = {
        bottom_search = true, -- use a classic bottom cmdline for search
        command_palette = true, -- position the cmdline and popupmenu together
        long_message_to_split = true, -- long messages will be sent to a split
        inc_rename = false, -- enables an input dialog for inc-rename.nvim
        lsp_doc_border = true, -- add a border to hover docs and signature help
      },

      -- cmdline = { enabled = true, view = 'cmdline_popup' },
      -- messages = { enabled = true },
      -- popupmenu = { enabled = true },
      -- lsp = {
      --   progress = { enabled = true },
      --   hover = { enabled = true },
      --   signature = { enabled = false },
      --   message = { enabled = false },
      -- },
      -- presets = {
      --   -- bottom_search = true,
      --   command_palette = true,
      --   long_message_to_split = true,
      -- },
    },
  },
}
