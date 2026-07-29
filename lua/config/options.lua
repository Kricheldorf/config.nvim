vim.o.number = true
vim.o.relativenumber = true

vim.o.mouse = 'a'

vim.o.showmode = false

-- single global statusline; stays visible when a floating terminal has focus
vim.o.laststatus = 3

vim.schedule(function() vim.o.clipboard = 'unnamedplus' end)

vim.o.breakindent = true

vim.o.undofile = true

vim.o.ignorecase = true
vim.o.smartcase = true

vim.o.signcolumn = 'yes'

vim.o.updatetime = 250
vim.o.timeoutlen = 600

vim.o.splitright = true
vim.o.splitbelow = true

vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

vim.o.inccommand = 'split'

vim.o.cursorline = true

vim.o.scrolloff = 10

vim.o.confirm = true

vim.o.sessionoptions = 'blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions'

vim.o.foldenable = true
vim.o.foldmethod = 'expr'
vim.o.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
vim.o.foldtext = ''
vim.o.foldlevelstart = 99
-- vim.o.foldcolumn = 'auto:9'
vim.o.fillchars = 'foldclose:▸,foldopen:▾'

-- vim.opt.fillchars = {
--   fold = ' ',
--   foldopen = '▾',
--   foldclose = '▸',
--   foldinner = ' ',
--   foldsep = ' ',
-- }

vim.opt.diffopt:append 'linematch:60' -- much better line matching
vim.opt.diffopt:append 'algorithm:histogram' -- smarter than default myers
vim.opt.fillchars:append 'diff:╱' -- nicer than default dashes

vim.o.autowriteall = true
-- pair with checktime autocmd
vim.opt.autoread = true

vim.opt.winbar = '%=%m %f '
