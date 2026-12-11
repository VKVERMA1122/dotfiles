return {
	"smoka7/multicursors.nvim",
	-- Neovim 0.13: disabled in favor of built-in |multicursor| (`Q`, `zq`, `q=`, `gQ`, `<C-LeftMouse>`).
	-- See `:h multicursor` and `lua/core/multicursor.lua`.
	-- Kept (not deleted) for easy rollback: set `enabled = true` to restore.
	enabled = false,
	dependencies = {
		"nvimtools/hydra.nvim",
	},
	opts = {},
	-- Load plugin when its commands are executed
	cmd = { "MCstart", "MCvisual", "MCclear", "MCpattern", "MCvisualPattern", "MCunderCursor" },
	keys = {
		{
			mode = { "v", "n" },
			"<Leader>m",
			"<cmd>MCstart<cr>",
			desc = "Create a selection for selected text or word under the cursor",
		},
	},
}
