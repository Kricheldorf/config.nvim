-- Trim spaces lines on lines for md files
vim.api.nvim_create_autocmd('BufWritePre', {
  pattern = '*.md',
  callback = function()
    local save = vim.fn.winsaveview()
    vim.cmd [[%s/\s\+$//e]]
    vim.fn.winrestview(save)
  end,
})

-- Setup folding on files when LSP supports foldingRange
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('lsp_attach_config', { clear = true }),
  desc = 'Setup on LspAttach',
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method 'textDocument/foldingRange' then
      local win = vim.api.nvim_get_current_win()
      vim.wo[win][0].foldmethod = 'expr'
      vim.wo[win][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'
      -- vim.wo[win][0].foldtext = 'v:lua.vim.lsp.foldtext()'
    end
  end,
})

-- highlight yank
vim.api.nvim_create_autocmd('TextYankPost', {
  group = vim.api.nvim_create_augroup('highlight_yank', { clear = true }),
  pattern = '*',
  desc = 'highlight selection on yank',
  callback = function() vim.highlight.on_yank { timeout = 200, visual = true } end,
})

-- restore cursor to file position in previous editing session
vim.api.nvim_create_autocmd('BufReadPost', {
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 0 and mark[1] <= line_count then
      vim.api.nvim_win_set_cursor(0, mark)
      -- defer centering slightly so it's applied after render
      vim.schedule(function() vim.cmd 'normal! zz' end)
    end
  end,
})

-- open help in vertical split
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'help',
  command = 'wincmd L',
})

-- auto resize splits when the terminal's window is resized
vim.api.nvim_create_autocmd('VimResized', {
  command = 'wincmd =',
})

-- allow <C-w>= to equalize snacks terminal splits (snacks locks winfix on the split axis)
-- defer because snacks sets winfix in Snacks.util.wo AFTER FileType fires and on a window that
-- doesn't exist yet at FileType time; BufWinEnter + vim.schedule runs after snacks finishes
local snacks_term_winfix_group = vim.api.nvim_create_augroup('snacks_terminal_winfix', { clear = true })
-- snacks locks one axis depending on split orientation (winfixheight for bottom/top,
-- winfixwidth for left/right); clear both so <C-w>= always equalizes
local function clear_term_winfix(win)
  vim.wo[win].winfixwidth = false
  vim.wo[win].winfixheight = false
end

vim.api.nvim_create_autocmd('BufWinEnter', {
  group = snacks_term_winfix_group,
  callback = function(args)
    if vim.bo[args.buf].filetype ~= 'snacks_terminal' then return end
    vim.schedule(function()
      for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
        clear_term_winfix(win)
      end
    end)
  end,
})

-- auto-session persists winfix per window (sessionoptions has localoptions+terminal) and
-- re-applies it AFTER BufWinEnter on restore, so re-clear once the session finishes loading
vim.api.nvim_create_autocmd('SessionLoadPost', {
  group = snacks_term_winfix_group,
  callback = function()
    vim.schedule(function()
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'snacks_terminal' then clear_term_winfix(win) end
      end
    end)
  end,
})

-- -- FIX: no auto continue comments on new line (not working)
-- vim.api.nvim_create_autocmd('FileType', {
--   group = vim.api.nvim_create_augroup('no_auto_comment', {}),
--   callback = function() vim.opt_local.formatoptions:remove { 'c', 'r', 'o' } end,
-- })

-- syntax highlighting for dotenv files
vim.api.nvim_create_autocmd('BufRead', {
  group = vim.api.nvim_create_augroup('dotenv_ft', { clear = true }),
  pattern = { '.env', '.env.*' },
  callback = function() vim.bo.filetype = 'dosini' end,
})

-- show cursorline only in active window enable
vim.api.nvim_create_autocmd({ 'WinEnter', 'BufEnter' }, {
  group = vim.api.nvim_create_augroup('active_cursorline', { clear = true }),
  callback = function() vim.opt_local.cursorline = true end,
})

-- show cursorline only in active window disable
vim.api.nvim_create_autocmd({ 'WinLeave', 'BufLeave' }, {
  group = 'active_cursorline',
  callback = function() vim.opt_local.cursorline = false end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('oil_neotest', { clear = true }),
  pattern = 'oil',
  callback = function()
    vim.keymap.set('n', '<leader>tr', function() require('neotest').run.run(require('oil').get_current_dir()) end, { buffer = true, desc = 'Test oil dir' })
  end,
})

-- trigger checktime on certain events to reload file if different from disk. Pair with autoread option
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold', 'CursorHoldI' }, {
  command = 'checktime',
})

-- Restart LSP clients to clear stale diagnostics (e.g. after switching git branches).
-- nvim-lspconfig dropped the legacy :LspRestart; native vim.lsp.enable ships none.
-- Stopping clients then re-editing refires FileType, which reattaches them fresh.
vim.api.nvim_create_user_command('LspRestart', function()
  for _, client in ipairs(vim.lsp.get_clients()) do
    client:stop()
  end
  vim.defer_fn(vim.cmd.edit, 200)
end, { desc = 'Restart LSP clients on current buffer' })

-- Populate quickfix with a branch's diff (merge-base). `-U0` = no context, so hunk
-- headers map cleanly to changed lines; one entry per hunk. Arg = base ref (default main).
vim.api.nvim_create_user_command('DiffQF', function(opts)
  local base = opts.args ~= '' and opts.args or 'main'
  local lines = vim.fn.systemlist(('git diff --no-color --relative -U0 %s...HEAD'):format(base))
  if vim.v.shell_error ~= 0 then
    vim.notify(table.concat(lines, '\n'), vim.log.levels.ERROR)
    return
  end
  local qf, file, cur = {}, nil, nil
  for _, l in ipairs(lines) do
    local newfile = l:match '^%+%+%+ b/(.*)'
    if newfile then
      file = newfile
    elseif l:sub(1, 3) == '@@ ' then
      cur = tonumber(l:match '^@@ %-%d+,?%d* %+(%d+)')
    elseif cur and l:sub(1, 1) == '+' then
      -- first added line of the hunk only; cur = nil disarms until next @@
      table.insert(qf, { filename = file, lnum = cur, text = l:sub(2) })
      cur = nil
    end
    -- '-' lines removed from new file: no lnum, skipped
  end
  vim.fn.setqflist(qf)
  if #qf == 0 then
    vim.notify('DiffQF: no changes vs ' .. base, vim.log.levels.WARN)
  else
    vim.cmd.copen()
  end
end, { nargs = '?', desc = 'Branch diff -> quickfix' })
