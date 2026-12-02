local function git_root()
	local root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]
	if vim.v.shell_error ~= 0 then
		return vim.fn.getcwd()
	end
	return root
end

local function project_files()
	return { cwd = git_root(), fd_opts = "--hidden" }
end

local function home_files()
	return { cwd = "~", fd_opts = "--hidden" }
end

local function in_git_root()
	return { cwd = git_root() }
end

-- Keymap callback that runs fzf-lua picker `name`. `opts` is a function so
-- values like the git root are computed when the key is pressed.
local function fzf(name, opts)
	return function()
		require("fzf-lua")[name](opts and opts())
	end
end

return {
	{
		"ibhagwan/fzf-lua",
		cond = not vim.g.vscode,
		dependencies = { "nvim-tree/nvim-web-devicons" },
		-- `cmd` so `:FzfLua ...` from other specs' keymaps (e.g. the git pickers
		-- in git.lua) can lazy-load this plugin; `keys` alone would not.
		cmd = "FzfLua",
		keys = {
			{ "<leader><space>", fzf("files", project_files), desc = "Find Files" },
			{ "<leader>/", fzf("lgrep_curbuf"), desc = "[/] Fuzzily search in current buffer" },
			{ "<leader>ff", fzf("files", project_files), desc = "[F]ind [F]iles" },
			{ "<leader>fF", fzf("files", home_files), desc = "[F]ind [F]iles from home" },
			{ "<leader>fr", fzf("oldfiles"), desc = "[F]ind [R]ecent files" },
			{ "<leader>fb", fzf("buffers"), desc = "[F]ind [B]uffers" },
			{ "<leader>fh", fzf("helptags"), desc = "[F]ind [H]elp" },
			{ "<leader>fw", fzf("grep_cword", in_git_root), desc = "[F]ind current [W]ord" },
			{ "<leader>fg", fzf("live_grep", in_git_root), desc = "[F]ind by [G]rep" },
			{ "<leader>fd", fzf("diagnostics_workspace"), desc = "[F]ind [D]iagnostics" },
			{ "<leader>fk", fzf("keymaps"), desc = "[F]ind [K]eymaps" },
			{ "<leader>f:", fzf("command_history"), desc = "[F]ind command history" },
			{ '<leader>f"', fzf("registers"), desc = "[F]ind registers" },
			{ "<leader>fp", fzf("resume"), desc = "[F]ind [P]revious (resume)" },
			{ "<leader>fz", fzf("zoxide"), desc = "[F]ind [Z]oxide directory" },
			{ "<leader>gc", fzf("git_commits"), desc = "[G]it [C]ommits" },
			{ "<leader>gS", fzf("git_status"), desc = "[G]it [S]tatus" },
		},
		config = function()
			local function dir_or_edit(selected, opts)
				local path = require("fzf-lua").path.entry_to_file(selected[1], opts).path
				if path and vim.fn.isdirectory(path) == 1 then
					require("oil").open(path)
				else
					require("fzf-lua").actions.file_edit(selected, opts)
				end
			end

			require("fzf-lua").setup({
				"telescope",
				fzf_colors = true,
				files = {
					actions = {
						["default"] = dir_or_edit,
					},
				},
			})
		end,
	},
	{
		"stevearc/oil.nvim",
		cond = not vim.g.vscode,
		dependencies = { "nvim-tree/nvim-web-devicons" },
		keys = {
			{
				"<leader>fe",
				function()
					require("oil").open()
				end,
				desc = "[F]ile [E]xplorer",
			},
		},
		lazy = false,
		opts = {
			default_file_explorer = true,
			-- Oil buffers are listed so lualine's tabline shows them while browsing, but oil
			-- keeps its hidden buffers around for 2s after you open a file from it, leaving a
			-- gray inactive "Oil" entry in the tabline. Clean them up immediately instead.
			cleanup_delay_ms = 0,
			buf_options = {
				buflisted = true,
			},
			view_options = {
				show_hidden = true,
			},
			win_options = {
				signcolumn = "yes:2",
			},
		},
	},
	{
		"refractalize/oil-git-status.nvim",
		dependencies = { "stevearc/oil.nvim" },
		opts = {},
	},
}
