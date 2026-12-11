-- ============================================================================
-- NEOVIM LUA CONFIG - NO PLUGINS
-- Save as: ~/.config/nvim/init.lua
-- ============================================================================

-- ============================================================================
-- LEADER KEY (set this first!)
-- ============================================================================
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- ============================================================================
-- GENERAL SETTINGS
-- ============================================================================
local opt = vim.opt

-- Line numbers
opt.number = true                -- Show line numbers
opt.relativenumber = true        -- Relative line numbers
opt.numberwidth = 4              -- Width of number column

-- Tabs and indentation
opt.tabstop = 4                  -- Number of spaces tabs count for
opt.shiftwidth = 4               -- Size of indent
opt.expandtab = true             -- Use spaces instead of tabs
opt.autoindent = true            -- Copy indent from current line
opt.smartindent = true           -- Smart autoindenting

-- Line wrapping
opt.wrap = false                 -- Don't wrap lines
opt.linebreak = true             -- Break lines at word boundaries

-- Search settings
opt.ignorecase = true            -- Ignore case when searching
opt.smartcase = true             -- Override ignorecase if search has uppercase
opt.hlsearch = true              -- Highlight search results
opt.incsearch = true             -- Show search matches as you type

-- Appearance
opt.termguicolors = true         -- True color support
opt.background = "dark"          -- Dark background
opt.signcolumn = "yes"           -- Always show sign column
opt.cursorline = true            -- Highlight current line
opt.scrolloff = 8                -- Lines to keep above/below cursor
opt.sidescrolloff = 8            -- Columns to keep left/right of cursor

-- Splits
opt.splitright = true            -- Split vertical windows to the right
opt.splitbelow = true            -- Split horizontal windows below

-- Clipboard
opt.clipboard = "unnamedplus"    -- Use system clipboard

-- Backup and undo
opt.swapfile = false             -- Don't create swap files
opt.backup = false               -- Don't create backup files
opt.undofile = true              -- Enable persistent undo
opt.undodir = os.getenv("HOME") .. "/.vim/undodir"

-- File search
opt.path:append("**")            -- Search recursively
opt.wildmenu = true              -- Command-line completion
opt.wildmode = "longest:full,full"
opt.wildignore:append("*/node_modules/*,*/.git/*,*/dist/*,*/build/*")

-- Syntax and highlighting
opt.syntax = "on"                -- Enable syntax highlighting
vim.cmd("filetype plugin indent on")  -- Enable filetype detection

-- Other
opt.mouse = "a"                  -- Enable mouse support
opt.backspace = "indent,eol,start"  -- Better backspace behavior
opt.iskeyword:append("-")        -- Treat dash as part of word
opt.showcmd = true               -- Show command in status line
opt.showmode = true              -- Show current mode
opt.updatetime = 300             -- Faster completion
opt.timeoutlen = 500             -- Time to wait for mapped sequence
vim.o.cmdheight = 1
opt.showtabline = 2

-- ============================================================================
-- KEYBINDINGS
-- ============================================================================
local keymap = vim.keymap.set

-- ============================================================================
-- GENERAL KEYBINDINGS
-- ============================================================================

-- Clear search highlights
keymap('n', '<leader>nh', ':nohl<CR>', { desc = 'Clear search highlights' })

-- Better window navigation
keymap('n', '<C-h>', '<C-w>h', { desc = 'Move to left window' })
keymap('n', '<C-j>', '<C-w>j', { desc = 'Move to bottom window' })
keymap('n', '<C-k>', '<C-w>k', { desc = 'Move to top window' })
keymap('n', '<C-l>', '<C-w>l', { desc = 'Move to right window' })

-- Resize windows
keymap('n', '<C-Up>', ':resize +2<CR>', { desc = 'Increase window height' })
keymap('n', '<C-Down>', ':resize -2<CR>', { desc = 'Decrease window height' })
keymap('n', '<C-Left>', ':vertical resize -2<CR>', { desc = 'Decrease window width' })
keymap('n', '<C-Right>', ':vertical resize +2<CR>', { desc = 'Increase window width' })

-- Better splits
keymap('n', '<leader>sv', '<C-w>v', { desc = 'Split vertically' })
keymap('n', '<leader>sh', '<C-w>s', { desc = 'Split horizontally' })
keymap('n', '<leader>se', '<C-w>=', { desc = 'Equal split sizes' })
keymap('n', '<leader>sx', ':close<CR>', { desc = 'Close current split' })

-- Tabs
keymap('n', '<leader>to', ':tabnew<CR>', { desc = 'Open new tab' })
keymap('n', '<leader>tx', ':tabclose<CR>', { desc = 'Close current tab' })
keymap('n', '<leader>tn', ':tabn<CR>', { desc = 'Next tab' })
keymap('n', '<leader>tp', ':tabp<CR>', { desc = 'Previous tab' })

-- Buffer navigation
keymap('n', '<leader>bn', ':bnext<CR>', { desc = 'Next buffer' })
keymap('n', '<leader>bp', ':bprevious<CR>', { desc = 'Previous buffer' })
keymap('n', '<leader>bd', ':bdelete<CR>', { desc = 'Delete buffer' })
keymap('n', '<leader>bl', ':buffers<CR>', { desc = 'List buffers' })

-- Move lines up/down
keymap('n', '<A-j>', ':m .+1<CR>==', { desc = 'Move line down' })
keymap('n', '<A-k>', ':m .-2<CR>==', { desc = 'Move line up' })
keymap('v', '<A-j>', ":m '>+1<CR>gv=gv", { desc = 'Move selection down' })
keymap('v', '<A-k>', ":m '<-2<CR>gv=gv", { desc = 'Move selection up' })

-- Better indenting
keymap('v', '<', '<gv', { desc = 'Indent left' })
keymap('v', '>', '>gv', { desc = 'Indent right' })

-- Stay in visual mode when indenting
keymap('v', '<', '<gv')
keymap('v', '>', '>gv')

-- Better paste
keymap('v', 'p', '"_dP', { desc = 'Paste without yanking' })

-- Select all
keymap('n', '<C-a>', 'ggVG', { desc = 'Select all' })

-- Save and quit
keymap('n', '<leader>w', ':w<CR>', { desc = 'Save file' })
keymap('n', '<leader>q', ':q<CR>', { desc = 'Quit' })
keymap('n', '<leader>Q', ':qa!<CR>', { desc = 'Quit all without saving' })

-- ============================================================================
-- FILE FINDING & GREP KEYBINDINGS
-- ============================================================================

-- Find files
keymap('n', '<leader>ff', ':find ', { desc = 'Find file' })

-- File explorer (netrw) - Toggle sidebar
keymap('n', '<leader>e', ':Lexplore<CR>', { desc = 'Toggle file explorer' })
keymap('n', '<leader>E', ':Ex<CR>', { desc = 'File explorer (fullscreen)' })

-- Grep in files and open quickfix
vim.api.nvim_create_user_command('Grep', function(opts)
  vim.cmd('vim /' .. opts.args .. '/ **/*')
  vim.cmd('copen')
end, { nargs = 1 })

keymap('n', '<leader>fg', ':Grep ', { desc = 'Grep in all files' })

-- Quickfix navigation
keymap('n', '<leader>co', ':copen<CR>', { desc = 'Open quickfix' })
keymap('n', '<leader>cc', ':cclose<CR>', { desc = 'Close quickfix' })
keymap('n', '<leader>cn', ':cnext<CR>', { desc = 'Next quickfix item' })
keymap('n', '<leader>cp', ':cprev<CR>', { desc = 'Previous quickfix item' })

-- Location list (similar to quickfix)
keymap('n', '<leader>lo', ':lopen<CR>', { desc = 'Open location list' })
keymap('n', '<leader>lc', ':lclose<CR>', { desc = 'Close location list' })
keymap('n', '<leader>ln', ':lnext<CR>', { desc = 'Next location item' })
keymap('n', '<leader>lp', ':lprev<CR>', { desc = 'Previous location item' })

-- ============================================================================
-- AUTOCOMMANDS
-- ============================================================================

-- Highlight on yank
vim.api.nvim_create_autocmd('TextYankPost', {
  callback = function()
    vim.highlight.on_yank({ timeout = 200 })
  end,
})

-- Remove trailing whitespace on save
vim.api.nvim_create_autocmd('BufWritePre', {
  pattern = '*',
  command = [[%s/\s\+$//e]],
})

-- Remember cursor position
vim.api.nvim_create_autocmd('BufReadPost', {
  callback = function()
    local mark = vim.api.nvim_buf_get_mark(0, '"')
    local lcount = vim.api.nvim_buf_line_count(0)
    if mark[1] > 0 and mark[1] <= lcount then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Set specific filetypes
vim.api.nvim_create_autocmd({'BufRead', 'BufNewFile'}, {
  pattern = {'*.txt', '*.md', '*.tex'},
  command = 'setlocal spell',  -- Enable spell check for text files
})

-- Auto-format on save for specific filetypes
vim.api.nvim_create_autocmd('BufWritePre', {
  pattern = {'*.lua', '*.py', '*.js', '*.ts'},
  callback = function()
    vim.lsp.buf.format({ async = false })
  end,
})

-- ============================================================================
-- SYNTAX HIGHLIGHTING & COLORS
-- ============================================================================

-- Enable syntax highlighting
vim.cmd("syntax enable")

-- Match parentheses highlighting
opt.showmatch = true             -- Highlight matching brackets
opt.matchtime = 2                -- Time to show matching bracket

-- Color settings (basic theme)
vim.cmd([[
  " Better colors for comments
  highlight Comment ctermfg=grey guifg=grey

  " Better search highlighting
  highlight Search ctermbg=Yellow ctermfg=Black guibg=Yellow guifg=Black
  highlight IncSearch ctermbg=Green ctermfg=Black guibg=Green guifg=Black

  " Better visual selection
  highlight Visual ctermbg=DarkGrey guibg=DarkGrey

  " Line number colors
  highlight LineNr ctermfg=grey guifg=grey
  highlight CursorLineNr ctermfg=Yellow guifg=Yellow cterm=bold gui=bold

  " Popup menu colors
  highlight Pmenu ctermbg=DarkGrey guibg=DarkGrey
  highlight PmenuSel ctermbg=Blue guibg=Blue ctermfg=White guifg=White
]])

-- ============================================================================
-- TREESITTER (Built-in since Neovim 0.5+)
-- ============================================================================
-- Note: Treesitter parsers need to be installed manually
-- Run: :TSInstall <language> for each language you want
-- Example: :TSInstall lua python javascript

-- Check if treesitter is available
local has_treesitter, treesitter = pcall(require, 'nvim-treesitter.configs')

if has_treesitter then
  treesitter.setup({
    -- A list of parser names, or "all"
    ensure_installed = {},  -- Leave empty for manual installation

    -- Install parsers synchronously (only applied to `ensure_installed`)
    sync_install = false,

    -- Automatically install missing parsers when entering buffer
    auto_install = false,

    highlight = {
      enable = true,        -- Enable treesitter-based highlighting

      -- Disable for large files
      disable = function(lang, buf)
        local max_filesize = 100 * 1024 -- 100 KB
        local ok, stats = pcall(vim.loop.fs_stat, vim.api.nvim_buf_get_name(buf))
        if ok and stats and stats.size > max_filesize then
          return true
        end
      end,

      additional_vim_regex_highlighting = false,
    },

    -- Indentation based on treesitter
    indent = {
      enable = true,
    },
  })
else
  -- Fallback to basic syntax highlighting if treesitter not available
  print("Treesitter not available, using basic syntax highlighting")
end

-- ============================================================================
-- NETRW SETTINGS (Built-in File Explorer)
-- ============================================================================
vim.g.netrw_banner = 0           -- Hide banner
vim.g.netrw_liststyle = 3        -- Tree view
vim.g.netrw_browse_split = 4     -- Open in previous window
vim.g.netrw_altv = 1             -- Open splits to the right
vim.g.netrw_winsize = 25         -- Width of explorer (25% of window)

-- ============================================================================
-- MISC
-- ============================================================================

-- Create undodir if it doesn't exist
local undodir = os.getenv("HOME") .. "/.vim/undodir"
if vim.fn.isdirectory(undodir) == 0 then
  vim.fn.mkdir(undodir, "p")
end

-- ============================================================================
-- BUILT-IN LSP SETUP (Neovim 0.10+ compatible, no plugins)
-- ============================================================================

-- Set up diagnostic signs
vim.fn.sign_define("DiagnosticSignError", { text = "✗", texthl = "DiagnosticSignError" })
vim.fn.sign_define("DiagnosticSignWarn",  { text = "!", texthl = "DiagnosticSignWarn" })
vim.fn.sign_define("DiagnosticSignInfo",  { text = "ℹ", texthl = "DiagnosticSignInfo" })
vim.fn.sign_define("DiagnosticSignHint",  { text = "", texthl = "DiagnosticSignHint" })

-- Configure diagnostics display
vim.diagnostic.config({
  virtual_text = true,
  signs = true,
  update_in_insert = false,
  underline = true,
  severity_sort = true,
  float = {
    focusable = false,
    style = "minimal",
    border = "rounded",
    source = "always",
    header = "",
    prefix = "",
  },
})

-- LSP keybindings (will be set per buffer)
local function lsp_keymaps(bufnr)
  local opts = { buffer = bufnr, silent = true }
  keymap('n', 'gd', '<cmd>lua vim.lsp.buf.definition()<CR>', opts)
  keymap('n', 'gD', '<cmd>lua vim.lsp.buf.declaration()<CR>', opts)
  keymap('n', 'gi', '<cmd>lua vim.lsp.buf.implementation()<CR>', opts)
  keymap('n', 'gr', '<cmd>lua vim.lsp.buf.references()<CR>', opts)
  keymap('n', 'K',  '<cmd>lua vim.lsp.buf.hover()<CR>', opts)
  keymap('n', '<C-k>', '<cmd>lua vim.lsp.buf.signature_help()<CR>', opts)
  keymap('n', '<leader>rn', '<cmd>lua vim.lsp.buf.rename()<CR>', opts)
  keymap('n', '<leader>ca', '<cmd>lua vim.lsp.buf.code_action()<CR>', opts)
  keymap('n', '<leader>f', '<cmd>lua vim.lsp.buf.format({ async = true })<CR>', opts)
  keymap('n', '<leader>ld', '<cmd>lua vim.diagnostic.open_float()<CR>', opts)
  keymap('n', '[d', '<cmd>lua vim.diagnostic.goto_prev()<CR>', opts)
  keymap('n', ']d', '<cmd>lua vim.diagnostic.goto_next()<CR>', opts)
end

-- Check if a command exists in PATH
local function command_exists(cmd)
  local ok, _ = pcall(vim.fn.executable, cmd)
  return ok and vim.fn.executable(cmd) == 1
end

-- Language server configurations
local lsp_config = {
  lua_ls = {
    cmd = { "lua-language-server" },
    settings = {
      Lua = {
        runtime = { version = "LuaJIT" },
        diagnostics = { globals = { "vim" } },
        workspace = { library = vim.api.nvim_get_runtime_file("", true) },
        telemetry = { enable = false },
      },
    },
  },
  pyright = {
    cmd = { "pyright-langserver", "--stdio" },
  },
  tsserver = {
    cmd = { "typescript-language-server", "--stdio" },
    -- Note: tsserver is usually bundled with `npm install -g typescript`
  },
  gopls = {
    cmd = { "gopls" },
  },
  rust_analyzer = {
    cmd = { "rust-analyzer" },
  },
  clangd = {
    cmd = { "clangd" },
  },
}

-- Map filetypes to language servers
local filetype_to_lsp = {
  lua = "lua_ls",
  python = "pyright",
  javascript = "tsserver",
  typescript = "tsserver",
  typescriptreact = "tsserver",
  go = "gopls",
  rust = "rust_analyzer",
  c = "clangd",
  cpp = "clangd",
}

-- Start LSP server if available
local function setup_lsp(lsp_name, bufnr)
  local config = lsp_config[lsp_name]
  if not config then
    print("No config found for LSP: " .. lsp_name)
    return
  end

  -- Check if the command exists
  local cmd = config.cmd[1]
  if not command_exists(cmd) then
    print("LSP not installed or not in PATH: " .. cmd)
    return
  end

  -- Start the server
  local opts = {
    name = lsp_name,
    cmd = config.cmd,
    on_attach = function(client, bufnr)
      lsp_keymaps(bufnr)
      -- Optional: notify on attach
      -- print("Attached LSP: " .. client.name)
    end,
    capabilities = vim.lsp.protocol.make_client_capabilities(),
    settings = config.settings,
    filetypes = {}, -- We handle filetypes manually
  }

  vim.lsp.start(opts)
end

-- Auto-start LSP based on filetype
vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    local lsp_name = filetype_to_lsp[ev.match]
    if lsp_name then
      -- Avoid duplicate attachments
      local clients = vim.lsp.get_clients({ bufnr = ev.buf })
      local already_attached = false
      for _, client in ipairs(clients) do
        if client.name == lsp_name then
          already_attached = true
          break
        end
      end
      if not already_attached then
        setup_lsp(lsp_name, ev.buf)
      end
    end
  end,
})
