-- Same as truncation_length in starship.toml
local MAX_PATH_PARTS = 3

-- The working directory as starship shows it: from the git repo root, or ~ outside a repo.
local function short_cwd()
	local cwd = vim.fn.getcwd()
	local root = vim.fs.root(cwd, ".git")
	local path = root and vim.fs.basename(root) .. cwd:sub(#root + 1) or vim.fn.fnamemodify(cwd, ":~")

	local parts = vim.split(path, "/", { trimempty = true })
	if #parts <= MAX_PATH_PARTS then
		return path
	end
	return table.concat(parts, "/", #parts - MAX_PATH_PARTS + 1)
end

return {
	{
		"nvim-lualine/lualine.nvim",
		cond = not vim.g.vscode,
		config = function()
			local c = vim.fn["gruvbox_material#get_configuration"]()
			local p = vim.fn["gruvbox_material#get_palette"](c.background, c.foreground, c.colors_override)

			local mid = { bg = p.bg_statusline2[1], fg = p.fg1[1] }
			-- shared by the buffer and tab pills in the tabline
			local pill_colors = {
				active = { fg = p.bg0[1], bg = p.blue[1], gui = "bold" },
				inactive = { fg = p.fg1[1], bg = p.bg_statusline3[1] },
			}

			require("lualine").setup({
				options = {
					icons_enabled = true,
					theme = "gruvbox-material",
					globalstatus = true,
					component_separators = { left = "   ", right = "   " },
					section_separators = { left = "▓▒░", right = "░▒▓" },
				},
				sections = {
					lualine_a = {
						{ "mode", separator = { left = "", right = "▓▒░" } },
					},
					lualine_b = {
						{ short_cwd },
					},
					lualine_c = {
						{ "branch", color = mid, separator = { right = "" }, draw_empty = true },
					},
					lualine_x = {
						{ "encoding", color = mid, separator = { left = "" }, draw_empty = true },
						{ "fileformat", color = mid },
						{ "filetype", color = mid },
					},
					lualine_z = {
						{ "location", separator = { left = "░▒▓", right = "" } },
					},
				},
				tabline = {
					lualine_a = {
						{
							"buffers",
							mode = 2, -- show position and name, for <leader>b1-9
							separator = { left = "", right = "" },
							padding = { left = 1, right = 1 },
							buffers_color = pill_colors,
							draw_empty = true,
							symbols = { alternate_file = "" },
							filetype_names = { oil = "Oil" },
						},
					},
					lualine_z = {
						{
							"tabs",
							separator = { left = "", right = "" },
							tabs_color = pill_colors,
						},
					},
				},
				extensions = {
					"fugitive",
				},
			})

			-- lualine only refreshes on its 1s timer or the events in options.refresh.events,
			-- which cover neither a cwd change (shown in lualine_b) nor a buffer being deleted.
			-- Without this, a closed buffer (e.g. the oil buffer cleaned up after opening a
			-- file from it) keeps rendering as a gray inactive tabline entry for up to a second.
			vim.api.nvim_create_autocmd({ "DirChanged", "BufDelete", "BufWipeout" }, {
				callback = function()
					vim.schedule(function()
						require("lualine").refresh()
					end)
				end,
			})

			-- When opening a file from fzf-lua, the buffer ends up unlisted (buflisted=false).
			-- fzf-lua's previewer loads files as unlisted buffers and deletes them on close;
			-- when the file is selected, the buffer is recreated via bufadd() which also starts
			-- unlisted. With no listed buffers, lualine's tabline renders an empty buffers
			-- component, causing the lualine_a section background (gray) to show through
			-- instead of being hidden. This forces any real file buffer (buftype="") to be
			-- listed so lualine counts it and renders the tabline correctly.
			vim.api.nvim_create_autocmd("BufWinEnter", {
				callback = function(ev)
					if vim.bo[ev.buf].buftype == "" and vim.api.nvim_buf_get_name(ev.buf) ~= "" then
						vim.bo[ev.buf].buflisted = true
					end
				end,
			})
		end,
	},
	{
		"brenoprata10/nvim-highlight-colors",
		opts = {
			render = "background",
			enable_named_colors = true,
			enable_tailwind = true,
		},
	},
}
