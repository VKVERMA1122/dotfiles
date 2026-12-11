-- Neovim 0.13 built-in directory explorer (replaces neo-tree.nvim).
--
-- `:edit <dir>` renders a `filetype=directory` buffer backed by
-- `runtime/plugin/dir.lua` (`nvim.dir` + `nvim.dir.fs`).
-- Default buffer-local keys: `<CR>` open, `-` parent, `R` reload,
-- `a` vsplit-open, `o` split-open. Plus `<Plug>(nvim-dir-*)` mappings,
-- `:bcd` buffer-local cwd, and the `DirReadPost` User event.
--
-- This module keeps the old neo-tree muscle memory (`<leader>e`, `<leader>E`)
-- working on top of the built-in, adds a sidebar that opens files in the
-- main window instead of trapping them in the narrow split, decorates
-- entries with Nerd Font icons (`:h dir-decorate`), and adds the file
-- operations neo-tree had (dir.lua itself is read-only, see `:h dir`).

local M = {}

local api = vim.api

--- Encode a codepoint as UTF-8.
--- Nerd Font glyphs live in the Private Use Area and are easily lost when the
--- file is edited by hand or by tooling, so they are stored as codepoints.
---@param cp integer
---@return string
local function utf8_char(cp)
	if cp < 0x80 then
		return string.char(cp)
	elseif cp < 0x800 then
		return string.char(0xC0 + math.floor(cp / 0x40), 0x80 + cp % 0x40)
	elseif cp < 0x10000 then
		return string.char(
			0xE0 + math.floor(cp / 0x1000),
			0x80 + math.floor(cp / 0x40) % 0x40,
			0x80 + cp % 0x40
		)
	end
	return string.char(
		0xF0 + math.floor(cp / 0x40000),
		0x80 + math.floor(cp / 0x1000) % 0x40,
		0x80 + math.floor(cp / 0x40) % 0x40,
		0x80 + cp % 0x40
	)
end

-- ---------------------------------------------------------------------------
-- Icons
--
-- `:h dir-decorate` recommends decorating with extmarks. NEVER rewrite the
-- line text for this: `:h dir-render` notes that `<CR>` resolves the line
-- under the cursor against the buffer name, so rewriting it opens a
-- nonexistent path. `virt_text_pos = "inline"` keeps the line text as the
-- plain entry name while shifting it right.
--
-- The marks are (re)applied from the `DirReadPost` handler instead of a
-- |nvim_set_decoration_provider()| redraw callback: resolving icons there
-- requires `require()`ing nvim-web-devicons (which defines highlights), and
-- that is not safe in redraw context.
-- ---------------------------------------------------------------------------

local icon_ns = api.nvim_create_namespace("NativeExplorerIcons")

local FALLBACK_DIR = utf8_char(0xF024B) .. " "
local FALLBACK_FILE = utf8_char(0xF0214) .. " "

--- Icon + highlight group for an entry.
---@param name string entry name (without the trailing `/`)
---@param is_dir boolean
---@return string icon, string? hl
local function icon_for(name, is_dir)
	if is_dir then
		return FALLBACK_DIR, "Directory"
	end
	-- nvim-web-devicons may not be on 'runtimepath' yet (it is a lazy
	-- dependency of bufferline/lualine); fall back to Snacks (always loaded)
	-- and finally to a generic glyph.
	local ok, devicons = pcall(require, "nvim-web-devicons")
	if ok then
		local icon, hl = devicons.get_icon(name, nil, { default = true })
		if icon then
			return icon, hl
		end
	end
	local ok_util, util = pcall(require, "snacks.util")
	if ok_util and util.icon then
		local icon, hl = util.icon(name, "file", { fallback = { file = FALLBACK_FILE } })
		if icon then
			return icon, hl
		end
	end
	return FALLBACK_FILE, nil
end

--- Add an icon extmark to every line of a directory listing.
---@param buf integer
local function decorate_buffer(buf)
	if vim.g.explorer_icons == false then
		return
	end
	if not api.nvim_buf_is_valid(buf) or vim.bo[buf].filetype ~= "directory" then
		return
	end
	api.nvim_buf_clear_namespace(buf, icon_ns, 0, -1)
	local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
	for row, line in ipairs(lines) do
		if line ~= "" then
			local is_dir = line:sub(-1) == "/"
			local name = is_dir and line:sub(1, -2) or line
			local icon, hl = icon_for(name, is_dir)
			if icon and icon ~= "" then
				if icon:sub(-1) ~= " " then
					icon = icon .. " "
				end
				api.nvim_buf_set_extmark(buf, icon_ns, row - 1, 0, {
					virt_text = { { icon, hl or "Normal" } },
					virt_text_pos = "inline",
				})
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Git status (neo-tree style)
--
-- `git status --porcelain` once per render, then decorate each line with a
-- status symbol at EOL and tint the entry name. Same extmark approach as the
-- icons, so line text stays a plain entry name (`:h dir-render`).
-- ---------------------------------------------------------------------------

local git_ns = api.nvim_create_namespace("NativeExplorerGit")

-- Status marks as codepoints. Plain Unicode (not Nerd Font) so they render
-- small and unobtrusive like neo-tree's, and cannot be stripped by tooling.
local GIT = {
	added = { icon = utf8_char(0x271A), hl = "GitSignsAdd", rank = 3 }, -- ✚
	modified = { icon = utf8_char(0x25CF), hl = "GitSignsChange", rank = 3 }, -- ●
	deleted = { icon = utf8_char(0x2716), hl = "GitSignsDelete", rank = 3 }, -- ✖
	renamed = { icon = utf8_char(0x2192), hl = "GitSignsChange", rank = 3 }, -- →
	copied = { icon = utf8_char(0x2295), hl = "GitSignsChange", rank = 3 }, -- ⊕
	conflict = { icon = utf8_char(0x26A0), hl = "GitSignsConflict", rank = 4 }, -- ⚠
	untracked = { icon = utf8_char(0x25A1), hl = "GitSignsUntracked", rank = 1 }, -- □
	ignored = { icon = utf8_char(0x00B7), hl = "Comment", rank = 0 }, -- ·
}

--- Map a porcelain status code (`XY`) to one of the keys in `GIT`.
---@param code string
---@return string?
local function status_of(code)
	if code == "??" then
		return "untracked"
	end
	if code == "!!" then
		return "ignored"
	end
	local x, y = code:sub(1, 1), code:sub(2, 2)
	if x == "U" or y == "U" or (x == "A" and y == "A") or (x == "D" and y == "D") then
		return "conflict"
	end
	local c = x ~= " " and x or y
	if c == "M" then
		return "modified"
	elseif c == "A" then
		return "added"
	elseif c == "D" then
		return "deleted"
	elseif c == "R" then
		return "renamed"
	elseif c == "C" then
		return "copied"
	end
	return nil
end

---@param path string
---@return string
local function path_key(path)
	return (vim.fs.normalize(path, { plain = true }):gsub("\\", "/"))
end

--- Build `{ files = {...}, dirs = {...} }` for {dir}, where `dirs` rolls up
--- the status of everything below a directory so parents light up too.
---@param dir string
---@return { files: table<string, string>, dirs: table<string, string> }?
local function git_status(dir)
	if vim.g.explorer_git == false or vim.fn.executable("git") == 0 then
		return nil
	end
	local top = vim.fn.systemlist({ "git", "-C", dir, "rev-parse", "--show-toplevel" })[1]
	if vim.v.shell_error ~= 0 or not top or top == "" then
		return nil
	end
	local res = vim.system({ "git", "-C", dir, "status", "--porcelain", "-z", "--untracked-files=normal" }, {
		text = true,
	}):wait()
	if res.code ~= 0 or not res.stdout or res.stdout == "" then
		return nil
	end

	local files = {} ---@type table<string, string>
	local dirs = {} ---@type table<string, string>
	local fields = {}
	for field in (res.stdout .. "\0"):gmatch("([^%z]*)%z") do
		fields[#fields + 1] = field
	end

	local i = 1
	while i <= #fields do
		local entry = fields[i]
		if entry ~= "" and #entry >= 4 then
			local code, rel = entry:sub(1, 2), entry:sub(4)
			local status = status_of(code)
			if status then
				local abs = path_key(vim.fs.joinpath(top, (rel:gsub("/$", ""))))
				files[abs] = status
				-- Roll up into ancestor directories.
				local parent = vim.fs.dirname(abs)
				local root = path_key(top)
				while parent and parent ~= root and parent ~= "/" do
					local cur = dirs[parent]
					if not cur or GIT[status].rank > GIT[cur].rank then
						dirs[parent] = status
					end
					parent = vim.fs.dirname(parent)
				end
			end
			-- `-z` emits the original path as a separate field for R/C entries.
			if code:sub(1, 1) == "R" or code:sub(1, 1) == "C" then
				i = i + 1
			end
		end
		i = i + 1
	end

	return { files = files, dirs = dirs }
end

--- Decorate listing lines with git status symbols and name colors.
---@param buf integer
local function decorate_git(buf)
	if not api.nvim_buf_is_valid(buf) or vim.bo[buf].filetype ~= "directory" then
		return
	end
	api.nvim_buf_clear_namespace(buf, git_ns, 0, -1)
	local status = git_status(api.nvim_buf_get_name(buf))
	if not status then
		return
	end
	local dir = api.nvim_buf_get_name(buf)
	local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
	for row, line in ipairs(lines) do
		if line ~= "" then
			local is_dir = line:sub(-1) == "/"
			local name = is_dir and line:sub(1, -2) or line
			local key = path_key(vim.fs.joinpath(dir, name))
			local st = (is_dir and status.dirs[key]) or status.files[key]
			local spec = st and GIT[st]
			if spec then
				-- Tint the entry name...
				api.nvim_buf_set_extmark(buf, git_ns, row - 1, 0, {
					end_col = #line,
					hl_group = spec.hl,
				})
				-- ...and show the mark at the right edge, like neo-tree.
				api.nvim_buf_set_extmark(buf, git_ns, row - 1, 0, {
					virt_text = { { spec.icon, spec.hl } },
					virt_text_pos = "right_align",
				})
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Hidden files
--
-- `:h dir-render` allows removing lines from a listing as long as the
-- remaining ones are still entry names. The listing is reloaded on toggle,
-- which re-fires `DirReadPost` and re-applies icons/git.
-- ---------------------------------------------------------------------------

--- Whether dotfiles are shown. Set `vim.g.explorer_show_hidden = false` to
--- start with them hidden.
M.show_hidden = vim.g.explorer_show_hidden ~= false

---@param buf integer
local function filter_hidden(buf)
	if M.show_hidden or not api.nvim_buf_is_valid(buf) then
		return
	end
	local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
	local kept = {}
	for _, line in ipairs(lines) do
		if not line:match("^%.") then
			kept[#kept + 1] = line
		end
	end
	if #kept ~= #lines then
		api.nvim_buf_set_lines(buf, 0, -1, false, kept)
	end
end

--- `H`: show/hide dotfiles in the listing.
function M.toggle_hidden()
	M.show_hidden = not M.show_hidden
	local buf = api.nvim_get_current_buf()
	if vim.bo[buf].filetype == "directory" then
		require("nvim.dir")._reload(buf)
	end
	vim.notify("Hidden files " .. (M.show_hidden and "shown" or "hidden"), vim.log.levels.INFO, { title = "Explorer" })
end

-- ---------------------------------------------------------------------------
-- Winbar: show which directory the listing is for
-- ---------------------------------------------------------------------------

---@param buf integer
local function apply_winbar(buf)
	if not api.nvim_buf_is_valid(buf) or vim.bo[buf].filetype ~= "directory" then
		return
	end
	local path = vim.fn.fnamemodify(api.nvim_buf_get_name(buf), ":~"):gsub("%%", "%%%%")
	-- Colored folder icon, subdued path text (neo-tree style root line).
	local bar = ("%%#Directory# " .. utf8_char(0xF024B) .. " %%#Comment#%s%%<"):format(path)
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		vim.wo[win].winbar = bar
		vim.w[win].explorer_winbar = true
	end
end

--- Clear the winbar we set, once a window stops showing a directory.
---@param buf integer
local function clear_winbar(buf)
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		if vim.w[win].explorer_winbar then
			vim.wo[win].winbar = ""
			vim.w[win].explorer_winbar = nil
		end
	end
end

--- Pre-load the icon backend outside any redraw callback.
local function setup_icons()
	if vim.g.explorer_icons == false then
		return
	end
	pcall(require, "nvim-web-devicons")
end

--- Diagnostic: report icon extmarks in the current directory buffer.
function M.debug_icons()
	local buf = api.nvim_get_current_buf()
	local marks = api.nvim_buf_get_extmarks(buf, icon_ns, 0, -1, { details = true })
	local out = {
		("filetype=%s"):format(vim.bo[buf].filetype),
		("nvim_dir=%s"):format(tostring(vim.b[buf].nvim_dir ~= nil)),
		("icon_marks=%d"):format(#marks),
	}
	for i, mark in ipairs(marks) do
		if i > 3 then
			break
		end
		local vt = mark[4] and mark[4].virt_text
		out[#out + 1] = ("  row=%d virt_text=%s"):format(mark[2], vim.inspect(vt))
	end
	local ok, devicons = pcall(require, "nvim-web-devicons")
	out[#out + 1] = ("devicons=%s"):format(tostring(ok))
	if ok then
		out[#out + 1] = ("sample icon for init.lua=%s"):format(tostring(devicons.get_icon("init.lua", nil, { default = true })))
	end
	vim.notify(table.concat(out, "\n"), vim.log.levels.INFO, { title = "Explorer icons" })
end

--- True when {buf} is a native directory/zip listing buffer.
---@param buf integer
local function is_dir_buf(buf)
	return vim.b[buf].nvim_dir ~= nil or vim.bo[buf].filetype == "directory"
end

--- Directory of the current file, or cwd when the buffer is unnamed.
local function current_dir()
	local name = api.nvim_buf_get_name(0)
	if name ~= "" then
		local stat = vim.uv.fs_stat(name)
		if stat and stat.type == "directory" then
			return name
		end
		local parent = vim.fs.dirname(name)
		if parent ~= "" and vim.fn.isdirectory(parent) == 1 then
			return parent
		end
	end
	return vim.fn.getcwd()
end

--- Toggle a neo-tree-style sidebar using the native explorer.
--- Opens the native `directory` buffer in a right-hand vsplit (width 40);
--- calling it again closes that window (like `Neotree toggle`).
M.sidebar_win = nil
function M.toggle_sidebar()
	if M.sidebar_win and api.nvim_win_is_valid(M.sidebar_win) then
		api.nvim_win_close(M.sidebar_win, false)
		M.sidebar_win = nil
		return
	end
	-- Fallback: close any other visible directory window (e.g. fullscreen `:edit .`).
	for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
		if api.nvim_win_is_valid(win) then
			local buf = api.nvim_win_get_buf(win)
			if is_dir_buf(buf) then
				api.nvim_win_close(win, false)
				M.sidebar_win = nil
				return
			end
		end
	end
	vim.cmd("vsplit")
	vim.cmd("wincmd L")
	M.sidebar_win = api.nvim_get_current_win()
	vim.cmd("edit " .. vim.fn.fnameescape(current_dir()))
	pcall(vim.cmd, "vertical resize 40")
end

--- Parse the listing line under the cursor.
---@param buf integer
---@return { name: string, dir: boolean }?
local function entry_under_cursor(buf)
	if api.nvim_get_current_buf() ~= buf then
		return nil
	end
	local line = api.nvim_get_current_line()
	if line == "" then
		return nil
	end
	local dir = line:sub(-1) == "/"
	local name = (dir and line:sub(1, -2) or line):gsub("%z", "\n")
	if name == "" then
		return nil
	end
	return { name = name, dir = dir }
end

--- Pick the "main" window: the widest non-directory, non-floating window in
--- the current tabpage that is not the current one. Stateless on purpose, so
--- it does not depend on sidebar bookkeeping.
---@return integer?
local function pick_main_win()
	local cur = api.nvim_get_current_win()
	local best, best_width = nil, -1
	for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
		if api.nvim_win_is_valid(win) and win ~= cur then
			if api.nvim_win_get_config(win).relative == "" then
				local buf = api.nvim_win_get_buf(win)
				local bt = vim.bo[buf].buftype
				if not is_dir_buf(buf) and bt ~= "terminal" and bt ~= "prompt" then
					local width = api.nvim_win_get_width(win)
					if width > best_width then
						best, best_width = win, width
					end
				end
			end
		end
	end
	return best
end

--- Smart `<CR>` for the native explorer.
--- * Directory entry  -> navigate in place (default behavior).
--- * File entry       -> open in the main window when one exists (so a file
---   is never trapped in the narrow sidebar split); otherwise default.
--- * Non-`directory` listings (e.g. `zip://`) -> default behavior.
function M.open_entry()
	local buf = api.nvim_get_current_buf()
	if not is_dir_buf(buf) then
		return
	end
	if vim.bo[buf].filetype ~= "directory" then
		require("nvim.dir")._open_entry()
		return
	end
	local entry = entry_under_cursor(buf)
	if not entry then
		return
	end
	local path = vim.fs.joinpath(api.nvim_buf_get_name(buf), entry.name)
	if entry.dir or vim.fn.isdirectory(path) == 1 then
		require("nvim.dir")._open_entry()
		return
	end
	local dst = pick_main_win()
	if not dst then
		-- Fullscreen explorer (single window): behave exactly like the built-in.
		require("nvim.dir")._open_entry()
		return
	end
	api.nvim_set_current_win(dst)
	vim.cmd("edit " .. vim.fn.fnameescape(path))
end

-- ---------------------------------------------------------------------------
-- File operations
--
-- `:h dir`: "The listing is read-only, dir.lua does not provide actions which
-- modify the filesystem." These fill that gap: each operation touches the
-- filesystem and then reloads the listing via `nvim.dir._reload()`, so line
-- text is never rewritten by hand (`:h dir-render`).
-- ---------------------------------------------------------------------------

--- Absolute path + entry for the line under the cursor.
---@param buf integer
---@return string? path, { name: string, dir: boolean }? entry
local function cursor_path(buf)
	if vim.bo[buf].filetype ~= "directory" then
		return nil, nil
	end
	local entry = entry_under_cursor(buf)
	if not entry then
		return nil, nil
	end
	-- Never let file operations act on the listing itself.
	if entry.name == "." or entry.name == ".." then
		return nil, nil
	end
	return vim.fs.joinpath(api.nvim_buf_get_name(buf), entry.name), entry
end

--- Go to the parent directory, keeping the cursor on the directory we came from.
--- Mirrors `<Plug>(nvim-dir-up)` (`nvim.dir._open_parent`), which dir.lua only
--- maps when `mapcheck`/`hasmapto` allow it — so it can be missing silently.
function M.go_up()
	require("nvim.dir")._open_parent()
end

---@param msg string
---@param level? integer
local function notify(msg, level)
	vim.notify(msg, level or vim.log.levels.INFO, { title = "Explorer" })
end

---@param buf integer
local function reload(buf)
	if api.nvim_buf_is_valid(buf) then
		require("nvim.dir")._reload(buf)
	end
end

--- Recursively copy a file or directory.
---@param src string
---@param dst string
---@return boolean ok, string? err
local function copy_path(src, dst)
	local stat = vim.uv.fs_stat(src)
	if not stat then
		return false, "source not found"
	end
	if stat.type == "directory" then
		if not vim.uv.fs_stat(dst) then
			local ok, err = vim.uv.fs_mkdir(dst, 493) -- 0755
			if not ok then
				return false, err
			end
		end
		for name, _ in vim.fs.dir(src) do
			local ok, err = copy_path(vim.fs.joinpath(src, name), vim.fs.joinpath(dst, name))
			if not ok then
				return false, err
			end
		end
		return true
	end
	local ok, err = vim.uv.fs_copyfile(src, dst)
	return ok == true, err
end

--- `a`: create a file, or a directory when the name ends with `/`.
function M.create_entry()
	local buf = api.nvim_get_current_buf()
	if vim.bo[buf].filetype ~= "directory" then
		return
	end
	local root = api.nvim_buf_get_name(buf)
	vim.ui.input({ prompt = "New (end with / for a directory): " }, function(input)
		if not input or input == "" then
			return
		end
		local is_dir = input:sub(-1) == "/"
		local rel = is_dir and input:sub(1, -2) or input
		if rel == "" then
			return
		end
		local path = vim.fs.joinpath(root, rel)
		if vim.uv.fs_stat(path) then
			notify("Already exists: " .. rel, vim.log.levels.WARN)
			return
		end
		vim.fn.mkdir(vim.fs.dirname(path), "p")
		if is_dir then
			vim.fn.mkdir(path, "p")
		else
			local fd = vim.uv.fs_open(path, "w", 420) -- 0644
			if not fd then
				notify("Could not create " .. rel, vim.log.levels.ERROR)
				return
			end
			vim.uv.fs_close(fd)
		end
		reload(buf)
	end)
end

--- `d`: delete the entry under the cursor (recursive for directories).
function M.delete_entry()
	local buf = api.nvim_get_current_buf()
	local path, entry = cursor_path(buf)
	if not path then
		return
	end
	local label = entry.name .. (entry.dir and "/" or "")
	local choice = vim.fn.confirm("Delete " .. label .. "?", "&Yes\n&No", 2)
	if choice ~= 1 then
		return
	end
	if vim.fn.delete(path, "rf") ~= 0 then
		notify("Could not delete " .. label, vim.log.levels.ERROR)
		return
	end
	reload(buf)
end

--- `r`: rename, or move into a subdirectory when the input contains `/`.
function M.rename_entry()
	local buf = api.nvim_get_current_buf()
	local path, entry = cursor_path(buf)
	if not path then
		return
	end
	local root = api.nvim_buf_get_name(buf)
	vim.ui.input({ prompt = "Rename/move to: ", default = entry.name }, function(input)
		if not input or input == "" or input == entry.name then
			return
		end
		local rel = input:gsub("/$", "")
		local dst = vim.fs.joinpath(root, rel)
		if vim.uv.fs_stat(dst) then
			notify("Already exists: " .. rel, vim.log.levels.WARN)
			return
		end
		vim.fn.mkdir(vim.fs.dirname(dst), "p")
		local ok, err = vim.uv.fs_rename(path, dst)
		if not ok then
			notify("Rename failed: " .. tostring(err), vim.log.levels.ERROR)
			return
		end
		reload(buf)
	end)
end

--- Clipboard for copy/cut/paste.
---@type { path: string, cut: boolean }?
M.yank = nil

--- `y`: mark the entry for copying.
function M.copy_entry()
	local buf = api.nvim_get_current_buf()
	local path, entry = cursor_path(buf)
	if not path then
		return
	end
	M.yank = { path = path, cut = false }
	notify("Copied " .. entry.name)
end

--- `x`: mark the entry for moving.
function M.cut_entry()
	local buf = api.nvim_get_current_buf()
	local path, entry = cursor_path(buf)
	if not path then
		return
	end
	M.yank = { path = path, cut = true }
	notify("Cut " .. entry.name)
end

--- `p`: paste the marked entry into the current listing.
function M.paste_entry()
	local buf = api.nvim_get_current_buf()
	if vim.bo[buf].filetype ~= "directory" then
		return
	end
	local yank = M.yank
	if not yank or not vim.uv.fs_stat(yank.path) then
		notify("Nothing to paste", vim.log.levels.WARN)
		return
	end
	local name = vim.fs.basename(yank.path)
	local dst = vim.fs.joinpath(api.nvim_buf_get_name(buf), name)
	if vim.uv.fs_stat(dst) then
		notify("Already exists: " .. name, vim.log.levels.WARN)
		return
	end
	if yank.cut then
		local ok, err = vim.uv.fs_rename(yank.path, dst)
		if not ok then
			notify("Move failed: " .. tostring(err), vim.log.levels.ERROR)
			return
		end
		M.yank = nil
	else
		local ok, err = copy_path(yank.path, dst)
		if not ok then
			notify("Copy failed: " .. tostring(err), vim.log.levels.ERROR)
			return
		end
	end
	reload(buf)
end

--- Apply the buffer-local explorer keymaps.
--- NOTE: `nvim.dir` force-maps `<CR>` -> `<Plug>(nvim-dir-open)` while it
--- renders a listing (after `FileType`), so this must also run deferred.
---@param buf integer
local function apply_keymaps(buf)
	if not api.nvim_buf_is_valid(buf) or not is_dir_buf(buf) then
		return
	end
	-- Also re-assert the `<Plug>` override: `runtime/plugin/dir.lua` defines
	-- `<Plug>(nvim-dir-open)` after init.lua runs, so whichever mapping was
	-- installed last must not win over the smart opener.
	pcall(vim.keymap.set, "n", "<Plug>(nvim-dir-open)", M.open_entry, {
		desc = "Open directory entry (files -> main window)",
	})
	vim.keymap.set("n", "<CR>", M.open_entry, { buffer = buf, desc = "Open entry (files -> main window)" })
	vim.keymap.set("n", "<C-v>", "<Plug>(nvim-dir-vsplit)", { buffer = buf, desc = "Open entry in vsplit" })
	vim.keymap.set("n", "<C-x>", "<Plug>(nvim-dir-split)", { buffer = buf, desc = "Open entry in split" })

	-- Parent directory. dir.lua only maps `-` when `mapcheck`/`hasmapto`
	-- allow it (`:h dir-mappings`), so map it explicitly; `<BS>` and `h` are
	-- the neo-tree habits.
	vim.keymap.set("n", "-", M.go_up, { buffer = buf, desc = "Parent directory" })
	vim.keymap.set("n", "<BS>", M.go_up, { buffer = buf, desc = "Parent directory" })
	vim.keymap.set("n", "h", M.go_up, { buffer = buf, desc = "Parent directory" })

	-- File operations (neo-tree style). `a` takes over dir.lua's default
	-- "open in vsplit" (`:h dir-mappings`); `<C-v>` covers that instead.
	vim.keymap.set("n", "a", M.create_entry, { buffer = buf, desc = "Create file/dir" })
	vim.keymap.set("n", "d", M.delete_entry, { buffer = buf, desc = "Delete entry" })
	vim.keymap.set("n", "r", M.rename_entry, { buffer = buf, desc = "Rename/move entry" })
	vim.keymap.set("n", "y", M.copy_entry, { buffer = buf, desc = "Copy entry" })
	vim.keymap.set("n", "x", M.cut_entry, { buffer = buf, desc = "Cut entry" })
	vim.keymap.set("n", "p", M.paste_entry, { buffer = buf, desc = "Paste entry" })

	vim.keymap.set("n", "H", M.toggle_hidden, { buffer = buf, desc = "Toggle hidden files" })
end

--- Apply now + after the current event loop tick + shortly after, so the
--- mapping always wins over `nvim.dir`'s own forced `<CR>` mapping.
---@param buf integer
local function apply_keymaps_soon(buf)
	apply_keymaps(buf)
	vim.schedule(function()
		apply_keymaps(buf)
	end)
	vim.defer_fn(function()
		apply_keymaps(buf)
	end, 20)
end

--- Open the native explorer fullscreen for the current file's directory.
function M.open_file_dir()
	vim.cmd("edit " .. vim.fn.fnameescape(current_dir()))
end

--- Open the native explorer for the cwd (fullscreen).
function M.open_cwd()
	vim.cmd("edit " .. vim.fn.fnameescape(vim.fn.getcwd()))
end

function M.setup()
	local group = api.nvim_create_augroup("NativeExplorer", { clear = true })

	setup_icons()

	-- Directory-buffer UI.
	api.nvim_create_autocmd("FileType", {
		group = group,
		pattern = "directory",
		desc = "Native explorer UI tweaks",
		callback = function(ev)
			vim.opt_local.number = false
			vim.opt_local.relativenumber = false
			vim.opt_local.signcolumn = "no"
			vim.opt_local.spell = false
			vim.opt_local.list = false
			vim.opt_local.cursorline = true
			pcall(vim.cmd, "setlocal winfixwidth")
			apply_keymaps_soon(ev.buf)
			apply_winbar(ev.buf)
			-- Listing content (filter/icons/git) is handled by `DirReadPost`,
			-- which fires on every render; this only covers buffers entered
			-- without a fresh render.
		end,
	})

	-- Re-assert the keymaps on every enter/render: `nvim.dir` force-maps
	-- `<CR>` -> `<Plug>(nvim-dir-open)` when it (re)renders a listing.
	api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
		group = group,
		pattern = "*",
		desc = "Keep smart <CR> on directory buffers",
		callback = function(ev)
			if is_dir_buf(ev.buf) then
				apply_keymaps_soon(ev.buf)
				apply_winbar(ev.buf)
			else
				clear_winbar(ev.buf)
			end
		end,
	})
	api.nvim_create_autocmd("User", {
		group = group,
		pattern = "DirReadPost",
		desc = "Re-apply smart <CR>, icons, git and winbar after a listing render",
		callback = function()
			local buf = api.nvim_get_current_buf()
			filter_hidden(buf)
			decorate_buffer(buf)
			decorate_git(buf)
			apply_keymaps_soon(buf)
			apply_winbar(buf)
		end,
	})

	-- Keep directory buffers OUT of the buffer list / tabline. The native
	-- explorer marks them `buflisted` on every render, so without this each
	-- visited folder piles up as a tab (like `.config//`, `nvim//`, ...).
	api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
		group = group,
		pattern = "*",
		desc = "Keep directory buffers unlisted (no tabline clutter)",
		callback = function(ev)
			if vim.b[ev.buf].nvim_dir ~= nil then
				vim.bo[ev.buf].buflisted = false
			end
		end,
	})
	api.nvim_create_autocmd("WinClosed", {
		group = group,
		pattern = "*",
		desc = "Forget closed sidebar window",
		callback = function(ev)
			if tonumber(ev.match) == M.sidebar_win then
				M.sidebar_win = nil
			end
		end,
	})

	-- Explorer keymaps (same `<leader>e` family neo-tree used).
	local map = vim.keymap.set
	map("n", "<leader>e", M.toggle_sidebar, { desc = "Explorer (native, sidebar)" })
	map("n", "<leader>fe", "<leader>e", { desc = "Explorer (native, sidebar)", remap = true })
	map("n", "<leader>E", M.open_cwd, { desc = "Explorer (native, cwd)" })
	map("n", "<leader>ed", M.open_file_dir, { desc = "Explorer (native, file dir)" })
	-- Old neo-tree `git_status` / `buffers` sources -> Snacks pickers.
	map("n", "<leader>ge", function()
		Snacks.picker.git_status()
	end, { desc = "Git Status (picker)" })
	map("n", "<leader>be", function()
		Snacks.picker.buffers()
	end, { desc = "Buffer Explorer (picker)" })

	api.nvim_create_user_command("ExplorerIconsDebug", function()
		M.debug_icons()
	end, { desc = "Report native explorer icon extmarks" })
end

return M
