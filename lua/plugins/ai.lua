local toggle_key = '<C-,>'

-- Inside herdr, run Claude in a real herdr pane (agent detection, labels,
-- persistence) instead of an embedded nvim terminal. The WebSocket/IDE
-- integration still works: claudecode.nvim's env vars are forwarded to the
-- pane via `herdr pane split --env`, so diffs/sends land back in this nvim.
local in_herdr = vim.env.HERDR_ENV == '1'

local function herdr_external_cmd(cmd, env)
  local env_flags = {}
  for k, v in pairs(env) do
    env_flags[#env_flags + 1] = '--env ' .. vim.fn.shellescape(k .. '=' .. tostring(v))
  end
  local script = table.concat({
    -- reuse: focus an existing claude pane in this tab instead of splitting again
    [[existing=$(herdr agent list | jq -r --arg tab "$HERDR_TAB_ID" '.result.agents[] | select(.agent == "claude" and .tab_id == $tab) | .pane_id' | head -n1)]],
    [[if [ -n "$existing" ]; then exec herdr agent focus "$existing"; fi]],
    'pane=$(herdr pane split --current --direction right --focus --cwd '
      .. vim.fn.shellescape(vim.fn.getcwd())
      .. ' '
      .. table.concat(env_flags, ' ')
      .. [[ | jq -r '.result.pane.pane_id')]],
    [[[ -n "$pane" ] || exit 1]],
    'herdr pane run "$pane" ' .. vim.fn.shellescape(cmd),
  }, '\n')
  return { 'sh', '-c', script }
end

return {
  {
    'coder/claudecode.nvim',
    version = '*',
    dependencies = { 'folke/snacks.nvim' },
    config = true,
    cmd = { 'ClaudeCode', 'ClaudeCodeFocus', 'ClaudeCodeSelectModel' },
    keys = {
      { '<leader>a', nil, desc = 'AI/Claude Code' },
      {
        '<leader>aN',
        function() vim.fn.jobstart({ 'kitty', '-d', vim.fn.getcwd(), 'nvim', '-c', 'ClaudeCodeFocus' }, { detach = true }) end,
        desc = 'New nvim+Claude session (kitty)',
      },
      { toggle_key, '<cmd>ClaudeCodeFocus<cr>', desc = 'Claude Code', mode = { 'n', 'x' } },
      { '<leader>af', '<cmd>ClaudeCodeFocus<cr>', desc = 'Focus Claude' },
      { '<leader>ar', '<cmd>ClaudeCode --resume<cr>', desc = 'Resume Claude' },
      { '<leader>aC', '<cmd>ClaudeCode --continue<cr>', desc = 'Continue Claude' },
      { '<leader>am', '<cmd>ClaudeCodeSelectModel<cr>', desc = 'Select Claude model' },
      { "<C-'>", '<cmd>ClaudeCodeAdd %<cr>', mode = 'n', desc = 'Add current buffer' },
      { "<C-'>", '<cmd>ClaudeCodeSend<cr>', mode = 'v', desc = 'Send to Claude' },
      {
        '<leader>as',
        '<cmd>ClaudeCodeTreeAdd<cr>',
        desc = 'Add file',
        ft = { 'NvimTree', 'neo-tree', 'oil', 'minifiles', 'netrw' },
      },
      { '<leader>aa', '<cmd>ClaudeCodeDiffAccept<cr>', desc = 'Accept diff' },
      { '<leader>ad', '<cmd>ClaudeCodeDiffDeny<cr>', desc = 'Deny diff' },
    },
    opts = {
      diff_opts = {
        open_in_new_tab = true,
      },
      terminal = in_herdr and {
        provider = 'external',
        provider_opts = { external_terminal_cmd = herdr_external_cmd },
      } or {
        provider = 'snacks',
        ---@module "snacks"
        ---@type snacks.win.Config|{}
        snacks_win_opts = {
          position = 'float',
          width = 0.9,
          height = 0.9,
          border = 'rounded',
          backdrop = false,
          -- mini.statusline skips floats; set it so the global bar (laststatus=3)
          -- keeps mini content while the terminal has focus
          wo = { statusline = '%!v:lua.MiniStatusline.active()' },
          keys = {
            claude_hide = {
              toggle_key,
              function(self) self:hide() end,
              mode = 't',
              desc = 'Hide',
            },
          },
        },
      },
    },
  },
}
