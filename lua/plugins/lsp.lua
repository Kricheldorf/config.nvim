return {
  {
    'neovim/nvim-lspconfig',
    event = { 'BufReadPre', 'BufNewFile' },
    dependencies = {
      { 'mason-org/mason.nvim', opts = {} },
      'mason-org/mason-lspconfig.nvim',
      'WhoIsSethDaniel/mason-tool-installer.nvim',
      { 'j-hui/fidget.nvim', opts = {} },
    },
    config = function()
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
          map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
          map('grr', function() Snacks.picker.lsp_references() end, '[G]oto [R]eferences')
          map('gri', function() Snacks.picker.lsp_implementations() end, '[G]oto [I]mplementation')
          map('gd', function() Snacks.picker.lsp_definitions() end, '[G]oto [D]efinition')
          map('grd', function() Snacks.picker.lsp_definitions() end, '[G]oto [D]efinition')
          map('grt', function() Snacks.picker.lsp_type_definitions() end, '[G]oto [T]ype Definition')
          map('gO', function() Snacks.picker.lsp_symbols() end, 'Open Document Symbols')
          map('gW', function() Snacks.picker.lsp_workspace_symbols() end, 'Open Workspace Symbols')

          map('<leader>ss', function() Snacks.picker.lsp_symbols() end, 'Open Document Symbols')
          map('<leader>sS', function() Snacks.picker.lsp_workspace_symbols() end, 'Open Workspace Symbols')

          map('grD', function() Snacks.picker.lsp_workspace_symbols() end, '[G]oto [D]eclaration')

          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if client and client:supports_method('textDocument/documentHighlight', event.buf) then
            local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.document_highlight,
            })

            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.clear_references,
            })

            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          -- inlay-hint toggle lives at `\H` (Snacks.toggle.inlay_hints) alongside other `\` toggles
        end,
      })

      ---@type table<string, vim.lsp.Config>
      local servers = {
        pyright = {},
        marksman = {},
        eslint = {
          settings = { workingDirectories = { mode = 'auto' } },
        },
        vtsls = {
          -- vtsls is the VS Code / Zed TypeScript server wrapper: full multi-project
          -- management + cross-project find-references. Root at the monorepo top
          -- (nx.json, pnpm-workspace.yaml or turbo.json) so its tsserver discovers and
          -- loads every project, matching how VS Code/Zed open the workspace. In NX,
          -- tsconfig path mappings pull lib source into each app program; in a pnpm
          -- workspace, tsconfig project references do. Either way grr on a lib symbol
          -- finds app consumers only when the server is rooted at the top.
          root_dir = function(bufnr, on_dir)
            local fname = vim.api.nvim_buf_get_name(bufnr)
            local start = fname ~= '' and fname or vim.uv.cwd()
            on_dir(
              vim.fs.root(start, { 'nx.json', 'pnpm-workspace.yaml', 'turbo.json' })
                or vim.fs.root(start, { 'tsconfig.json', 'jsconfig.json', 'package.json', '.git' })
            )
          end,
          settings = {
            -- Big monorepo in one program => bump tsserver heap (default 3072 MB).
            typescript = { tsserver = { maxTsServerMemory = 8192 } },
            javascript = { tsserver = { maxTsServerMemory = 8192 } },
          },
        },
        lua_ls = {
          root_markers = { '.luarc.json', '.luarc.jsonc', '.luacheckrc', '.stylua.toml', 'stylua.toml', 'selene.toml', 'selene.yml', '.git', 'lua' },
          -- Workspace library is provided on-demand by lazydev.nvim, so no giant
          -- runtime scan here (which previously caused a double "Loading workspace").
          settings = {
            Lua = {
              runtime = { version = 'LuaJIT' },
              workspace = { checkThirdParty = false },
              completion = { callSnippet = 'Replace' },
            },
          },
        },
      }

      local ensure_installed = vim.tbl_keys(servers or {})
      -- Tools that are not LSP servers but should still be installed by Mason.
      vim.list_extend(ensure_installed, { 'stylua', 'sqlfluff' })

      require('mason-tool-installer').setup { ensure_installed = ensure_installed }

      for name, server in pairs(servers) do
        vim.lsp.config(name, server)
        vim.lsp.enable(name)
      end
    end,
  },

  {
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = {
      library = {
        -- Load luvit types when the `vim.uv` word is found.
        { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
      },
    },
  },

  {
    'dmmulroy/ts-error-translator.nvim',
    ft = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
    config = function() require('ts-error-translator').setup {} end,
  },
}
