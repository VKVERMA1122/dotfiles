return {
	-- Loaded eagerly so the native 0.13 explorer (`lua/core/explorer.lua`) can
	-- show file icons right away. Otherwise this is only a lazy dependency of
	-- bufferline/lualine, so `nvim .` would render generic glyphs until those
	-- plugins load.
	"nvim-tree/nvim-web-devicons",
	lazy = false,
	opts = {
		default = true,
	},
}
