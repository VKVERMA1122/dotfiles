-- Neovim 0.13 built-in multicursor (replaces multicursors.nvim).
--
-- See `:h multicursor` (`repeat.txt`). Built-ins that need NO mapping:
--   Q toggle · zq{motion} place cursors · v_Q one per line
--   <C-LeftMouse> toggle · q= follow mode · CTRL-L clear · gQ restore
--   ]C / [C jump between cursors · g CTRL-A ascending counter
-- Cursors live as extmarks in the `nvim.multicursor` namespace and are
-- inspectable with `:marks nvim.multicursor`.

local M = {}

local api = vim.api

--- Return the `nvim.multicursor` namespace id, or nil.
local function namespace()
	return api.nvim_get_namespaces()["nvim.multicursor"]
end

--- True when the current buffer has active multicursors.
function M.active()
	local ns = namespace()
	if not ns then
		return false
	end
	return #api.nvim_buf_get_extmarks(0, ns, 0, -1, { limit = 1 }) > 0
end

--- Clear multicursors in the current buffer (same as `CTRL-L`, `:h mcursor-clear`).
function M.clear()
	local ns = namespace()
	if ns then
		api.nvim_buf_clear_namespace(0, ns, 0, -1)
	end
end

function M.setup()
	local map = vim.keymap.set

	-- Transition alias: old `multicursors.nvim` used `<leader>m` (MCstart).
	map({ "n", "x" }, "<leader>m", "Q", { desc = "Multicursor toggle (Q)", remap = true })
	map("n", "<leader>mx", M.clear, { desc = "Multicursor clear" })
	map("n", "<leader>mr", "gQ", { desc = "Multicursor restore", remap = true })
	map("n", "<leader>mf", "q=", { desc = "Multicursor follow mode", remap = true })

	-- `<C-l>` is both "move to right split" (see core/keymaps.lua) and 0.13's
	-- `CTRL-L` "clear multicursors". Make it context-aware so neither breaks.
	map("n", "<C-l>", function()
		if M.active() then
			M.clear()
		else
			vim.cmd("wincmd l")
		end
	end, { desc = "Right split (clears multicursor if active)" })

	-- Ensure the multicursor highlight exists even on minimal colorschemes.
	pcall(api.nvim_set_hl, 0, "MCursor", { link = "Cursor", default = true })
end

return M
