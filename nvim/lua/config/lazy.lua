local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out, "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	spec = {
		{
			{ import = "plugins" },
			{ import = "plugins.lsp" },
			{ import = "plugins.mini-nvim" },
		},
	},
	defaults = {
		-- By default, only LazyVim plugins will be lazy-loaded. Your custom plugins will load during startup.
		-- If you know what you're doing, you can set this to `true` to have all your custom plugins lazy-loaded by default.
		lazy = true,
		-- It's recommended to leave version=false for now, since a lot the plugin that support versioning,
		-- have outdated releases, which may break your Neovim install.
		version = false, -- always use the latest git commit
		-- version = "*", -- try installing the latest stable version for plugins that support semver
	},
	install = { colorscheme = { "habamax" } },
	change_detection = {
		notify = false,
	},
	checker = {
		enabled = false, -- check for plugin updates periodically
		notify = false, -- notify on update
	}, -- automatically check for plugin updates
	performance = {
		rtp = {
			-- disable some rtp plugins
			-- 0.13 notes:
			-- * `netrwPlugin` stays disabled so the new built-in directory
			--   browser (`filetype=directory`, `runtime/plugin/dir.lua`) owns `:edit <dir>`.
			-- * Do NOT disable `dir.lua` / `zip.lua` (the new 0.13 `|dir|` + `|zip|`
			--   browsers); they have no `disabled_plugins` entry and must stay enabled.
			-- * `zipPlugin` below only disables the legacy vimscript zip browser
			--   (use `:packadd old-zip` if you ever need it back).
			disabled_plugins = {
				"gzip",
				"matchit",
				"matchparen", -- Disabled, potentially replaced by mini.pairs or similar
				"netrwPlugin",
				"tarPlugin",
				"tohtml",
				"tutor",
				"zipPlugin",
			},
		},
	},
})
