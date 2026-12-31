return {
	"folke/noice.nvim",
	cond = not vim.g.vscode,
	-- load at startup: with VeryLazy, startup warnings get wiped before noice shows them
	lazy = false,
	priority = 1000,
	dependencies = { "MunifTanjim/nui.nvim" },
	keys = {
		{ "<leader>nh", "<cmd>Noice history<cr>", desc = "Notification history" },
		{ "<leader>nl", "<cmd>Noice last<cr>", desc = "Last notification" },
		{ "<leader>nd", "<cmd>Noice dismiss<cr>", desc = "Dismiss notifications" },
	},
	opts = {
		cmdline = {
			view = "cmdline_popup",
			format = {
				cmdline = { icon = ">" },
				search_down = { icon = "/" },
				search_up = { icon = "?" },
			},
		},
		lsp = {
			progress = { enabled = false }, -- fidget handles this
			signature = { enabled = false },
		},
		views = {
			cmdline_popup = { border = { style = "rounded" } },
			hover = { border = { style = "rounded" } },
			mini = { border = { style = "rounded" }, position = { row = -2 } },
			notify = { border = { style = "rounded" } },
			popup = { border = { style = "rounded" } },
		},
	},
}
