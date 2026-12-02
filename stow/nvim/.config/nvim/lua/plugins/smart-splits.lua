local keys = {}
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	table.insert(keys, {
		"<A-" .. key .. ">",
		function()
			require("smart-splits")["move_cursor_" .. dir]()
		end,
		desc = "Move to window " .. dir,
	})
	table.insert(keys, {
		"<C-A-" .. key .. ">",
		function()
			require("smart-splits")["resize_" .. dir]()
		end,
		desc = "Resize window " .. dir,
	})
end

return {
	"mrjones2014/smart-splits.nvim",
	cond = not vim.g.vscode,
	lazy = false,
	opts = {
		-- resize one cell per keypress; matches the tmux resize-pane amount
		default_amount = 1,
	},
	keys = keys,
}
