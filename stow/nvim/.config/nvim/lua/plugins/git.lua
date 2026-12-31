return {
	{
		"tpope/vim-fugitive",
		-- `cmd` so `:Git`/`:GBrowse` typed by hand work before any fugitive keymap
		-- has fired (same reason fzf-lua declares `cmd = "FzfLua"`).
		cmd = { "Git", "GBrowse" },
		keys = {
			{ "<leader>gs", "<cmd>Git<cr>", desc = "Git status" },
			{ "<leader>gb", "<cmd>Git blame<cr>", desc = "Git blame file" },
			{ "<leader>gd", "<cmd>Gvdiffsplit<cr>", desc = "Git diff file" },
			{ "<leader>go", "<cmd>FzfLua git_branches<cr>", desc = "Check out git branch" },
			{ "<leader>gza", "<cmd>FzfLua git_stash<cr>", desc = "Apply git stash" },
			{ "<leader>gzp", "<cmd>Git stash pop<cr>", desc = "Pop latest git stash" },
			-- :GBrowse needs a per-forge handler; vim-rhubarb below supplies the
			-- GitHub one. `:` rather than `<cmd>` in visual mode so the '<,'> range
			-- comes along and the URL points at the selected lines.
			{ "<leader>gw", ":GBrowse<cr>", mode = { "n", "x" }, desc = "Open in browser (git remote)" },
			{ "<leader>gW", ":GBrowse!<cr>", mode = { "n", "x" }, desc = "Copy browser URL (git remote)" },
		},
	},
	"tpope/vim-rhubarb",
	{
		"lewis6991/gitsigns.nvim",
		opts = {
			signs = {
				add = { text = "+" },
				change = { text = "~" },
				delete = { text = "_" },
				topdelete = { text = "‾" },
				changedelete = { text = "~" },
			},
			on_attach = function(bufnr)
				local gs = require("gitsigns")
				local function map(keys, func, desc)
					vim.keymap.set("n", keys, func, { buffer = bufnr, desc = desc })
				end

				map("]h", function()
					gs.nav_hunk("next")
				end, "Next hunk")
				map("[h", function()
					gs.nav_hunk("prev")
				end, "Previous hunk")
				map("<leader>ghp", gs.preview_hunk, "Preview hunk")
				map("<leader>ghs", gs.stage_hunk, "Stage or unstage hunk")
				map("<leader>ghr", gs.reset_hunk, "Reset hunk")
				map("<leader>ghR", gs.reset_buffer, "Reset all hunks in file")
				map("<leader>gB", gs.blame_line, "Git blame line")
				map("<leader>ub", gs.toggle_current_line_blame, "Toggle git line blame")
				map("<leader>gD", gs.diffthis, "Git diff file (gitsigns)")
			end,
		},
	},
}
