return {
	{ "numToStr/Comment.nvim", opts = {} },
	{
		"tpope/vim-sleuth",
		init = function()
			-- Don't guess from neighbouring files: that runs backticks in folder names as commands
			vim.g.sleuth_neighbor_limit = 0
		end,
	},
	{
		"lukas-reineke/indent-blankline.nvim",
		main = "ibl",
		cond = not vim.g.vscode,
		opts = {
			indent = {
				char = "│",
			},
		},
	},
	{
		url = "https://codeberg.org/andyg/leap.nvim",
		dependencies = { "tpope/vim-repeat" },
		keys = {
			{ "s", "<Plug>(leap)", mode = { "n", "x", "o" }, desc = "Leap" },
			{ "gs", "<Plug>(leap-from-window)", mode = { "n", "x", "o" }, desc = "Leap from window" },
		},
	},
	{
		"danilamihailov/beacon.nvim",
		-- opts must stay (even empty) so lazy calls setup(); upstream's lua rewrite
		-- dropped the ft_ignore option and hardcodes its ignore list instead.
		opts = {},
	},
	{ "lukas-reineke/virt-column.nvim", opts = {} },
	{
		"folke/todo-comments.nvim",
		cond = not vim.g.vscode,
		dependencies = { "nvim-lua/plenary.nvim" },
		event = "VimEnter",
		keys = {
			{ "<leader>st", "<cmd>TodoFzfLua<cr>", desc = "Todos" },
		},
		opts = {},
	},
}
