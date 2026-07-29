-- A softer backdrop just for the definition jump, so it reads differently from
-- a plain flash (which has no backdrop). Blends Comment toward Normal so the
-- dim is gentle rather than abrupt. Re-derived on every colorscheme change.
local function set_flash_def_backdrop()
  local function blend(fg, bg, alpha)
    if not (fg and bg) then return nil end
    local fr, fgc, fb = math.floor(fg / 65536) % 256, math.floor(fg / 256) % 256, fg % 256
    local br, bgc, bb = math.floor(bg / 65536) % 256, math.floor(bg / 256) % 256, bg % 256
    return string.format(
      '#%02x%02x%02x',
      math.floor(fr * alpha + br * (1 - alpha) + 0.5),
      math.floor(fgc * alpha + bgc * (1 - alpha) + 0.5),
      math.floor(fb * alpha + bb * (1 - alpha) + 0.5)
    )
  end
  local comment = vim.api.nvim_get_hl(0, { name = 'Comment', link = false }).fg
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false }).fg
  -- 0.55 -> a bit brighter than a comment, well short of full text = subtle dim
  local fg = blend(comment, normal, 0.55)
  if fg then vim.api.nvim_set_hl(0, 'FlashDefBackdrop', { fg = fg }) end
end
set_flash_def_backdrop()
vim.api.nvim_create_autocmd('ColorScheme', { callback = set_flash_def_backdrop })

-- Flash: jump to a match, then LSP go-to-definition on the landing spot.
-- Falls back to references when there is no definition, or the cursor is
-- already sitting on the definition.
local function flash_jump_definition()
  require('flash').jump {
    highlight = {
      backdrop = true,
      groups = { backdrop = 'FlashDefBackdrop' },
    },
    action = function(match, state)
      state:hide()
      vim.api.nvim_set_current_win(match.win)
      vim.api.nvim_win_set_cursor(match.win, match.pos)

      local bufnr = vim.api.nvim_win_get_buf(match.win)
      local clients = vim.lsp.get_clients { bufnr = bufnr, method = 'textDocument/definition' }
      if #clients == 0 then return Snacks.picker.lsp_references() end

      local client = clients[1]
      local params = vim.lsp.util.make_position_params(match.win, client.offset_encoding)
      client:request('textDocument/definition', params, function(err, result)
        local locs = (not err and result) and (vim.islist(result) and result or { result }) or {}
        if vim.tbl_isempty(locs) then return Snacks.picker.lsp_references() end

        -- already at the definition? -> references instead
        local cur = vim.api.nvim_win_get_cursor(0)
        local cur_uri = vim.uri_from_bufnr(0)
        for _, loc in ipairs(locs) do
          local uri = loc.uri or loc.targetUri
          local range = loc.range or loc.targetSelectionRange
          if uri == cur_uri and range and range.start.line + 1 == cur[1] then return Snacks.picker.lsp_references() end
        end

        Snacks.picker.lsp_definitions()
      end, bufnr)
    end,
  }
end

return {
  { 'NMAC427/guess-indent.nvim', event = { 'BufReadPre', 'BufNewFile' }, opts = {} },

  { 'windwp/nvim-autopairs', event = 'InsertEnter', opts = {} },

  {
    'folke/flash.nvim',
    event = 'VeryLazy',
    ---@type Flash.Config
    opts = {
      highlight = {
        backdrop = false,
      },
      modes = {
        -- f/F/t/T: highlight the matches, but keep syntax colors on everything
        -- else (flash dims the whole buffer here by default)
        char = { highlight = { backdrop = false } },
      },
    },
    keys = {
      {
        '<c-;>',
        mode = { 'n', 'x', 'o' },
        function()
          require('flash').jump {
            highlight = {
              backdrop = true,
              groups = { backdrop = 'FlashDefBackdrop' },
            },
          }
        end,
        desc = 'Flash',
      },
      { 'S', mode = { 'n', 'x', 'o' }, function() require('flash').treesitter() end, desc = 'Flash Treesitter' },
      { '<C-S-;>', mode = 'n', flash_jump_definition, desc = 'Flash jump to definition' },
    },
  },

  {
    'stevearc/oil.nvim',
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    config = function()
      CustomOilBar = function()
        local path = vim.fn.expand '%'
        path = path:gsub('oil://', '')
        return '  ' .. vim.fn.fnamemodify(path, ':.')
      end

      local oil = require 'oil'
      oil.setup {
        columns = { 'icon' },
        lsp_file_methods = {
          timeout_ms = 3000,
          autosave_changes = true,
        },
        keymaps = {
          ['<C-h>'] = false,
          ['<C-l>'] = false,
          ['<C-k>'] = false,
          ['<C-j>'] = false,
          ['<M-h>'] = 'actions.select_split',
          ['<C-t>'] = {
            callback = function() Snacks.terminal(nil, { cwd = oil.get_current_dir() }) end,
            desc = 'oil: open terminal in dir',
          },
          gs = {
            callback = function()
              -- get the current directory
              local prefills = { paths = oil.get_current_dir() }

              local grug_far = require 'grug-far'
              -- instance check
              if not grug_far.has_instance 'explorer' then
                grug_far.open {
                  instanceName = 'explorer',
                  prefills = prefills,
                  staticTitle = 'Find and Replace from Explorer',
                }
              else
                grug_far.get_instance('explorer'):open()
                -- updating the prefills without clearing the search and other fields
                grug_far.get_instance('explorer'):update_input_values(prefills, false)
              end
            end,
            desc = 'oil: Search in directory',
          },
        },
        win_options = {
          winbar = '%{v:lua.CustomOilBar()}',
        },
        view_options = {
          show_hidden = true,
          is_always_hidden = function(name, _)
            local folder_skip = { 'dev-tools.locks', 'dune.lock', '_build' }
            return vim.tbl_contains(folder_skip, name)
          end,
        },
      }

      vim.keymap.set('n', '-', '<CMD>Oil<CR>', { desc = 'Open parent directory' })
      vim.keymap.set('n', '<space>-', require('oil').toggle_float)
    end,
  },

  {
    'jake-stewart/multicursor.nvim',
    branch = '1.0',
    event = 'VeryLazy',
    config = function()
      local mc = require 'multicursor-nvim'
      mc.setup()

      local set = vim.keymap.set

      set({ 'n', 'x' }, '<C-n>', function() mc.matchAddCursor(1) end)
      set({ 'n', 'x' }, '<C-S-n>', function() mc.matchSkipCursor(1) end)
      set({ 'n', 'x' }, '<C-p>', function() mc.matchAddCursor(-1) end)
      set({ 'n', 'x' }, '<C-S-p>', function() mc.matchSkipCursor(-1) end)
      set({ 'n', 'x' }, '<leader><C-n>', mc.matchAllAddCursors)

      set({ 'n', 'x' }, '<up>', function() mc.lineAddCursor(-1) end)
      set({ 'n', 'x' }, '<down>', function() mc.lineAddCursor(1) end)
      set({ 'n', 'x' }, '<leader><up>', function() mc.lineSkipCursor(-1) end)
      set({ 'n', 'x' }, '<leader><down>', function() mc.lineSkipCursor(1) end)

      set('n', '<c-leftmouse>', mc.handleMouse)
      set('n', '<c-leftdrag>', mc.handleMouseDrag)
      set('n', '<c-leftrelease>', mc.handleMouseRelease)

      set({ 'n', 'x' }, '<c-q>', function()
        if mc.cursorsEnabled() then
          mc.disableCursors()
        else
          mc.addCursor()
        end
      end)

      set('n', '<esc>', function()
        if not mc.cursorsEnabled() then
          mc.enableCursors()
        elseif mc.hasCursors() then
          mc.clearCursors()
        else
          -- fall through to default <esc>
        end
      end)

      set({ 'n', 'x' }, '<left>', mc.prevCursor)
      set({ 'n', 'x' }, '<right>', mc.nextCursor)
      set({ 'n', 'x' }, '<leader>x', mc.deleteCursor)
      set('n', '<leader>gv', mc.restoreCursors)
      set('n', '<leader>a', mc.alignCursors)
      set('x', 'S', mc.splitCursors)
      set('x', 'M', mc.matchCursors)
    end,
  },

  {
    'rgroli/other.nvim',
    cmd = 'Other',
    keys = { { '<leader>gt', desc = 'Go to other file' } },
    config = function()
      require('other-nvim').setup {
        mappings = {
          { pattern = '(.*)%.spec%.ts$', target = '%1.ts' },
          { pattern = '(.*)%.spec%.tsx$', target = '%1.tsx' },
          { pattern = '(.*)%.ts$', target = '%1.spec.ts' },
          { pattern = '(.*)%.tsx$', target = '%1.spec.tsx' },
          -- i18n locale files: cycle en -> nl -> he -> en
          { pattern = '(.*)/en%.json$', target = '%1/nl.json' },
          { pattern = '(.*)/nl%.json$', target = '%1/he.json' },
          { pattern = '(.*)/he%.json$', target = '%1/en.json' },
        },
        hooks = {
          -- Land on the same line number when jumping between locale files
          -- (e.g. en.json -> nl.json). Other jumps keep default behavior.
          onOpenFile = function(filename, _)
            local is_locale = function(name) return name:match '^%a%a%.json$' ~= nil end
            local src = vim.fn.expand '%:t'
            local tgt = vim.fn.fnamemodify(filename, ':t')
            if not (is_locale(src) and is_locale(tgt)) then return true end

            local line = vim.fn.line '.'
            vim.cmd('edit ' .. vim.fn.fnameescape(filename))
            vim.api.nvim_win_set_cursor(0, { math.min(line, vim.fn.line '$'), 0 })
            return false -- we opened it ourselves
          end,
        },
        style = {
          border = 'solid',
          seperator = '|',
          width = 0.7,
          minHeight = 2,
        },
      }
      vim.keymap.set('n', '<leader>gt', '<cmd>Other<CR>', { noremap = true, silent = true })
    end,
  },

  {
    'rmagatti/auto-session',
    lazy = false,
    ---@module "auto-session"
    ---@type AutoSession.Config
    opts = {
      suppressed_dirs = { '~/', '~/Projects', '~/Downloads', '/', '~/Code', '~/.config', '~/dotfiles' },
      -- persist nvim-dap breakpoints across sessions (not covered by sessionoptions)
      save_extra_cmds = {
        function()
          local ok, dap_bp = pcall(require, 'dap.breakpoints')
          if not ok then return nil end
          local entries = {}
          for bufnr, buf_bps in pairs(dap_bp.get()) do
            local fname = vim.api.nvim_buf_get_name(bufnr)
            if fname ~= '' then
              for _, b in ipairs(buf_bps) do
                local q = function(s) return s and string.format('%q', s) or 'nil' end
                entries[#entries + 1] = string.format(
                  '{file=%q,line=%d,condition=%s,log_message=%s,hit_condition=%s}',
                  fname,
                  b.line,
                  q(b.condition),
                  q(b.logMessage),
                  q(b.hitCondition)
                )
              end
            end
          end
          if #entries == 0 then return nil end
          return 'lua for _,e in ipairs({'
            .. table.concat(entries, ',')
            .. "}) do if vim.fn.filereadable(e.file)==1 then pcall(function() local b=vim.fn.bufnr(e.file,true); vim.fn.bufload(b); require('dap.breakpoints').set({condition=e.condition,log_message=e.log_message,hit_condition=e.hit_condition},b,e.line) end) end end"
        end,
      },
    },
  },

  {
    'otavioschwanck/arrow.nvim',
    dependencies = {
      { 'nvim-tree/nvim-web-devicons' },
    },
    config = function()
      require('arrow').setup {
        show_icons = true,
        leader_key = '<C-e>', -- Recommended to be a single key
        buffer_leader_key = '<M-e>', -- Per Buffer Mappings
      }

      -- Jump directly to bookmarked file by index
      for i = 1, 9 do
        vim.keymap.set('n', '<M-' .. i .. '>', function()
          -- if the arrow menu float is focused, close it first so :edit lands in the real window
          if vim.b.arrow_current_mode ~= nil then vim.api.nvim_win_close(0, true) end
          require('arrow.persist').go_to(i)
        end, { desc = 'Arrow go to file ' .. i })
      end
    end,
  },

  {
    'MagicDuck/grug-far.nvim',
    cmd = 'GrugFar',
    opts = {},
  },

  {
    'L3MON4D3/LuaSnip',
    dependencies = { 'rafamadriz/friendly-snippets' },
    config = function()
      local ls = require 'luasnip'

      require('luasnip.loaders.from_vscode').lazy_load()

      vim.keymap.set({ 'i' }, '<C-K>', function() ls.expand() end, { silent = true })
      vim.keymap.set({ 'i', 's' }, '<C-L>', function() ls.jump(1) end, { silent = true })
      vim.keymap.set({ 'i', 's' }, '<C-J>', function() ls.jump(-1) end, { silent = true })

      vim.keymap.set({ 'i', 's' }, '<C-E>', function()
        if ls.choice_active() then ls.change_choice(1) end
      end, { silent = true })
    end,
  },
}
