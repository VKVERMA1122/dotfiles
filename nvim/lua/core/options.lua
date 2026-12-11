local opt = vim.opt

-- General
opt.relativenumber = true
opt.number = true
opt.cursorline = true
opt.termguicolors = true
opt.showmode = false
opt.mouse = "a" -- 0.13: also enables `<C-LeftMouse>` multicursor toggle
-- 0.13: 'autoread' now uses filesystem watchers (realtime, no `:checktime` needed).
opt.autoread = true
opt.clipboard = "unnamedplus"
opt.swapfile = true
opt.undofile = true
opt.confirm = true

-- Indentation
opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.autoindent = true

-- Search
opt.ignorecase = true
opt.smartcase = true

-- Splits
opt.splitright = true
opt.splitbelow = true
opt.backspace = "indent,eol,start"

-- UI
opt.wrap = false
opt.scrolloff = 4
opt.sidescrolloff = 8
opt.signcolumn = "yes"
opt.numberwidth = 3
opt.fillchars = "eob: ,fold: ,foldopen:,foldsep: ,foldclose:"
opt.cmdheight = 0

-- Folds
opt.foldcolumn = "0"
opt.foldlevel = 99
opt.foldlevelstart = 99
opt.foldenable = true
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"

-- Font (family name differs between Windows and Linux fontconfig)
local nerd_font = vim.fn.has("win32") == 1 and "FiraCode NFM" or "FiraCode Nerd Font Mono"
opt.guifont = nerd_font .. ":h14"

-- Highlight on yank (0.13: `vim.hl.on_yank()` is deprecated, use `vim.hl.hl_op()`).
local highlight_group = vim.api.nvim_create_augroup("YankHighlight", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
	callback = function()
		vim.hl.hl_op({ higroup = "IncSearch", timeout = 150 })
	end,
	group = highlight_group,
	pattern = "*",
})

-- Windows shell options
if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
	vim.opt.shell = vim.fn.executable("pwsh") == 1 and "pwsh" or "powershell"
	vim.opt.shellcmdflag =
		"-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command [Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.Encoding]::UTF8;"
	vim.opt.shellredir = "-RedirectStandardOutput %s -NoNewWindow -Wait"
	vim.opt.shellpipe = "2>&1 | Out-File -Encoding UTF8 %s; exit $LastExitCode"
	vim.opt.shellquote = ""
	vim.opt.shellxquote = ""
end

-- Neovide
if vim.g.neovide then
	vim.o.guifont = nerd_font .. ":h10.5"
	vim.g.neovide_padding_top = 0
	vim.g.neovide_scale_factor = 1.0
	vim.g.neovide_padding_bottom = 0
	vim.g.neovide_padding_right = 0
	vim.g.neovide_padding_left = 0
	vim.g.neovide_cursor_antialiasing = true
	vim.g.neovide_refresh_rate_idle = 5
	vim.g.neovide_refresh_rate = 60
	vim.g.neovide_theme = "auto"
	vim.g.neovide_hide_mouse_when_typing = true
	vim.g.neovide_cursor_animation_length = 0
end

-- Terminal options
vim.api.nvim_create_autocmd("TermOpen", {
	group = vim.api.nvim_create_augroup("term_options", { clear = true }),
	callback = function()
		vim.opt.number = false
		vim.opt.relativenumber = false
	end,
})

-- LSP folding + buffer-local project directory (0.13 `:bcd`, `:h project-dir`)
vim.api.nvim_create_autocmd("LspAttach", {
	callback = function(args)
		local client = vim.lsp.get_client_by_id(args.data.client_id)
		if not client then
			return
		end

		if client:supports_method("textDocument/foldingRange") then
			local win = vim.api.nvim_get_current_win()
			vim.wo[win].foldmethod = "expr"
			vim.wo[win].foldexpr = "v:lua.vim.lsp.foldexpr()"
		end

		-- Give the buffer its own working directory (the LSP root), so `gf`,
		-- `:!`, `:edit sub/file` and the native explorer resolve relative
		-- paths against the project instead of the global cwd.
		-- Set `vim.g.lsp_bcd = false` before startup to disable.
		if vim.g.lsp_bcd == false or vim.bo[args.buf].buftype ~= "" then
			return
		end
		local root = client.root_dir
		if not root and client.workspace_folders and client.workspace_folders[1] then
			local ok, fname = pcall(vim.uri.to_fname, client.workspace_folders[1].uri)
			root = ok and fname or nil
		end
		if not root or root == "" or vim.fn.isdirectory(root) == 0 then
			return
		end
		-- Never override a directory the user (or dir.lua) set deliberately.
		local has_local = vim.fn.haslocaldir(-1, -1, args.buf) == 1 -- buffer `:bcd`
			or vim.fn.haslocaldir(0) == 1 -- window `:lcd`
			or vim.fn.haslocaldir(-1) == 1 -- tab `:tcd`
		if has_local then
			return
		end
		vim.api.nvim_buf_call(args.buf, function()
			vim.api.nvim_cmd({ cmd = "bcd", args = { root } }, {})
		end)
	end,
})
vim.api.nvim_create_autocmd("LspDetach", { command = "setl foldexpr<" })

-- Help in vertical split
vim.api.nvim_create_autocmd("FileType", {
	pattern = "help",
	command = "wincmd L",
})

-- Auto resize splits
vim.api.nvim_create_autocmd("VimResized", {
	command = "wincmd =",
})

-- No auto continue comments
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("no_auto_comment", {}),
	callback = function()
		vim.opt_local.formatoptions:remove({ "c", "r", "o" })
	end,
})

-- Dotenv files
vim.api.nvim_create_autocmd("BufRead", {
	group = vim.api.nvim_create_augroup("dotenv_ft", { clear = true }),
	pattern = { ".env", ".env.*" },
	callback = function()
		vim.bo.filetype = "dosini"
	end,
})

-- Cursorline only in active window
local active_cursorline = vim.api.nvim_create_augroup("active_cursorline", { clear = true })
vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter" }, {
	group = active_cursorline,
	callback = function()
		vim.opt_local.cursorline = true
	end,
})
vim.api.nvim_create_autocmd({ "WinLeave", "BufLeave" }, {
	group = active_cursorline,
	callback = function()
		vim.opt_local.cursorline = false
	end,
})
