return {
	"akinsho/bufferline.nvim",
	dependencies = { "nvim-tree/nvim-web-devicons" },
	event = "VeryLazy",
	version = "*",
	keys = {
		{ "<Tab>", "<cmd>BufferLineCycleNext<cr>", desc = "Next Buffer" },
		{ "<S-Tab>", "<cmd>BufferLineCyclePrev<cr>", desc = "Prev Buffer" },
	},
	opts = {
		options = {
			custom_filter = function(bufnr)
				-- 0.13: `directory` (native explorer) hidden like the old neo-tree pane.
				local excluded = { "dashboard", "alpha", "ministarter", "snacks_dashboard", "directory" }
				return not vim.tbl_contains(excluded, vim.bo[bufnr].filetype)
			end,
			mode = "buffer",
			diagnostics = "nvim_lsp",
			diagnostics_update_on_event = true, -- use nvim's diagnostic handler
			buffer_close_icon = "󰅖",
			modified_icon = "● ",
			close_icon = " ",
			left_trunc_marker = " ",
			right_trunc_marker = " ",
			offsets = {
				{
					-- 0.13 native explorer uses `filetype=directory` (was `neo-tree`).
					filetype = "directory",
					text = "File Explorer",
					text_align = "left",
					separator = true,
				},
			},
		},
	},
}
