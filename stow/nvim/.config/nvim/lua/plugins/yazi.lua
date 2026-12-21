-- yazi file manager in a floating window. Oil stays the directory editor
-- (`nvim dir/`, <leader>fe); yazi is for browsing with previews.
-- `-` = "up from this file", after vim-vinegar / oil's `-`.
-- Inside yazi: <F1> help, <C-v>/<C-x>/<C-t> open in vsplit/split/tab,
-- <C-s> grep the folder with fzf-lua, <C-q> selection to quickfix.
return {
	"mikavilpas/yazi.nvim",
	cond = not vim.g.vscode,
	version = "*",
	event = "VeryLazy",
	dependencies = {
		{ "nvim-lua/plenary.nvim", lazy = true },
	},
	keys = {
		{ "<leader>-", mode = { "n", "v" }, "<cmd>Yazi<cr>", desc = "Yazi at current file" },
	},
	---@type YaziConfig | {}
	opts = {
		open_for_directories = false, -- oil handles `nvim dir/`
		keymaps = {
			show_help = "<f1>",
		},
		integrations = {
			grep_in_directory = "fzf-lua",
			grep_in_selected_files = "fzf-lua",
		},
	},
}
