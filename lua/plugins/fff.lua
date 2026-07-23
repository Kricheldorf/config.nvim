-- Testing fff.nvim (Rust file finder) on <leader><space>.
-- Snacks.picker.smart() previously held this key — disabled in snacks.lua.
return {
  'dmtrKovalenko/fff.nvim',
  cmd = { 'FFFScan' },

  build = function()
    -- downloads a prebuilt binary or falls back to cargo build
    require('fff.download').download_or_build_binary()
  end,
  opts = {
    prompt = '🦑 ',
    prompt_vim_mode = true,
    debug = {
      enabled = false,
      show_scores = false,
    },
  },
  keys = {
    { '<leader><space>', function() require('fff').find_files() end, desc = 'Find Files (fff)' },
    { '<leader>.', function() require('fff').resume() end, desc = 'Resume fff (repeat)' },
    -- grep namespace: fff takes over <leader>sg / sw; snacks equivalents moved to sG / sW
    { '<leader>sg', function() require('fff').live_grep() end, desc = 'LiFFFe grep' },
    { '<leader>sz', function() require('fff').live_grep { grep = { modes = { 'fuzzy', 'plain' } } } end, desc = 'Live fffuzzy grep' },
    { '<leader>sw', function() require('fff').live_grep { query = vim.fn.expand '<cword>' } end, desc = 'Search current word (fff)' },
  },
}
