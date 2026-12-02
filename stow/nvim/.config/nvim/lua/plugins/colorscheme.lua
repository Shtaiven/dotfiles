local colorscheme = "gruvbox-material"

local transparent = {
	"TabLineFill",
	"WinSeparator",
	"NormalFloat",
	"FloatBorder",
	"FloatTitle",
}

return {
	"sainnhe/gruvbox-material",
	cond = not vim.g.vscode,
	lazy = false,
	priority = 1000,
	config = function()
		vim.g.gruvbox_material_disable_italic_comment = 1
		vim.g.gruvbox_material_background = "hard"
		vim.g.gruvbox_material_dim_inactive_windows = 1
		vim.g.gruvbox_material_diagnostic_text_highlight = 1
		vim.g.gruvbox_material_disable_terminal_colors = 1
		vim.g.gruvbox_material_transparent_background = 2
		vim.g.gruvbox_material_better_performance = 1

		vim.api.nvim_create_autocmd("ColorScheme", {
			pattern = colorscheme,
			callback = function()
				for _, group in ipairs(transparent) do
					vim.api.nvim_set_hl(0, group, { bg = "NONE" })
				end
				vim.api.nvim_set_hl(0, "LazyNormal", { bg = "NONE", fg = "NONE" })
			end,
		})

		-- Setting 'background' (even to its current value) resets the default highlight
		-- groups without firing ColorScheme, so TabLineFill falls back to TabLine's gray.
		-- Neovim does this on every resume from ctrl-z, when it re-queries the terminal's
		-- background color. Reapply the colorscheme so its groups and the overrides above
		-- come back (and lualine, which listens for ColorScheme, rebuilds its highlights).
		-- g:colors_name is already cleared by then, so don't guard on it.
		vim.api.nvim_create_autocmd("OptionSet", {
			pattern = "background",
			callback = vim.schedule_wrap(function()
				vim.cmd.colorscheme(colorscheme)
			end),
		})

		vim.cmd.colorscheme(colorscheme)
	end,
}
