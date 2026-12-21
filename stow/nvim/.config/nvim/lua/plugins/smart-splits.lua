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
	-- v3 moved multiplexer support out of core into separate backend plugins
	dependencies = {
		"smart-splits-nvim/backend-tmux",
		"smart-splits-nvim/backend-wezterm",
	},
	opts = {
		-- first detected wins; tmux goes first since it runs inside the terminal
		mux = {
			backend = { "smart-splits-backend-tmux", "smart-splits-backend-wezterm" },
			warn_if_unusable = false, -- plain terminals (e.g. ghostty) have no backend
		},
		-- resize one cell per keypress; matches the tmux resize-pane amount
		resize = { amount = 1 },
	},
	keys = keys,
}
