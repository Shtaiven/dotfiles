-- The repo of the current file (or oil folder), wherever nvim was started
local function git_root()
	local source = require("oil").get_current_dir() or 0
	-- ~/.config files are symlinks into the dotfiles repo
	local real_path = vim.fn.resolve(vim.api.nvim_buf_get_name(0))
	return vim.fs.root(source, ".git") or vim.fs.root(real_path, ".git") or vim.fn.getcwd()
end

local function in_home()
	return { cwd = "~" }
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
		-- `cmd` so the `:FzfLua ...` keymaps in lsp.lua can lazy-load this plugin;
		-- `keys` alone would not.
		cmd = "FzfLua",
		keys = {
			{ "<leader><space>", fzf("files", in_git_root), desc = "Find files" },
			{ "<leader>/", fzf("lgrep_curbuf"), desc = "Search in this file" },
			{ "<leader>ff", fzf("files", in_git_root), desc = "Find files" },
			{ "<leader>fF", fzf("files", in_home), desc = "Find files from home" },
			{ "<leader>fr", fzf("oldfiles"), desc = "Recent files" },
			{ "<leader>fb", fzf("buffers"), desc = "Open buffers" },
			{ "<leader>sw", fzf("grep_cword", in_git_root), desc = "Word under cursor" },
			{ "<leader>sg", fzf("live_grep", in_git_root), desc = "Grep in project" },
			{ "<leader>xx", fzf("diagnostics_workspace"), desc = "All diagnostics" },
			{ "<leader>s:", fzf("command_history"), desc = "Command history" },
			{ '<leader>s"', fzf("registers"), desc = "Registers" },
			{ "<leader>sp", fzf("resume"), desc = "Resume last search" },
			{ "<leader>fz", fzf("zoxide"), desc = "Zoxide directories" },
			{ "<leader>hh", fzf("helptags"), desc = "Help pages" },
			{ "<leader>hk", fzf("keymaps"), desc = "My and plugin keymaps" },
			{
				"<leader>hb",
				function()
					require("builtin_keys").pick()
				end,
				desc = "Built-in keys",
			},
			{ "<leader>gc", fzf("git_commits", in_git_root), desc = "Git commits" },
			{ "<leader>gS", fzf("git_status", in_git_root), desc = "Git status (picker)" },
			{ "<leader>go", fzf("git_branches", in_git_root), desc = "Check out git branch" },
			{ "<leader>gza", fzf("git_stash", in_git_root), desc = "Apply git stash" },
		},
		config = function()
			local function dir_or_edit(selected, opts)
				local entry = #selected == 1 and require("fzf-lua").path.entry_to_file(selected[1], opts)
				if entry and vim.fn.isdirectory(entry.path) == 1 then
					require("oil").open(entry.path)
				else
					require("fzf-lua").actions.file_edit_or_qf(selected, opts)
				end
			end

			require("fzf-lua").setup({
				"telescope",
				fzf_colors = true,
				files = {
					-- the default plus directories, which dir_or_edit opens in oil
					fd_opts = "--color=never --type f --type l --type d --exclude .git --exclude .jj",
					actions = {
						["default"] = dir_or_edit,
					},
				},
				grep = {
					hidden = true,
					rg_opts = '--glob "!.git" --column --line-number --no-heading --color=always --smart-case --max-columns=4096 -e',
				},
			})
		end,
	},
	{
		"stevearc/oil.nvim",
		cond = not vim.g.vscode,
		dependencies = { "nvim-tree/nvim-web-devicons" },
		keys = {
			{ "<leader>fe", "<cmd>Oil<cr>", desc = "File explorer" },
		},
		lazy = false,
		opts = {
			-- Oil buffers are listed so lualine's tabline shows them while browsing, but oil
			-- keeps its hidden buffers around for 2s after you open a file from it, leaving a
			-- gray inactive "Oil" entry in the tabline. Clean them up immediately instead.
			cleanup_delay_ms = 0,
			buf_options = {
				buflisted = true,
			},
			keymaps = {
				-- the global <leader>fd can't use oil's `oil://` paths
				["<leader>fd"] = { "actions.cd", mode = "n" },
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
		cond = not vim.g.vscode,
		dependencies = { "stevearc/oil.nvim" },
		opts = {},
	},
}
