-- The open buffers, numbered as in lualine's tabline
local function numbered_buffers()
	local spec = {}
	for i, buf in ipairs(require("lualine.components.buffers").bufpos2nr) do
		if i > 9 then -- only <leader>b1-9 are mapped
			break
		end
		local name = require("which-key.extras").bufname(buf)
		spec[i] = {
			tostring(i),
			function()
				vim.api.nvim_set_current_buf(buf)
			end,
			desc = name,
			icon = { cat = "file", name = name },
		}
	end
	return spec
end

return {
	"folke/which-key.nvim",
	cond = not vim.g.vscode,
	event = "VeryLazy",
	keys = {
		{
			"<leader>?",
			function()
				require("which-key").show({ global = false })
			end,
			desc = "Keymaps for this buffer",
		},
	},
	opts = {
		preset = "helix",
		win = {
			border = "rounded",
		},
		spec = {
			mode = { "n", "x" },
			{ "<leader>b", group = "Buffer", expand = numbered_buffers },
			{ "<leader>t", group = "Tab" },
			{ "<leader>f", group = "Find/Files" },
			{ "<leader>s", group = "Search" },
			{ "<leader>x", group = "Diagnostics" },
			{ "<leader>l", group = "Plugins/Tools" },
			{ "<leader>g", group = "Git" },
			{ "<leader>gh", group = "Hunks" },
			{ "<leader>gz", group = "Stash" },
			{ "<leader>w", group = "Window" },
			{ "<leader>c", group = "Code" },
			{ "<leader>q", group = "Quit" },
			{ "<leader>u", group = "UI Toggles" },
			{ "<leader>n", group = "Notifications" },
			{ "<leader>r", group = "Remote" },
			{ "g", group = "Goto" },
			{ "z", group = "Folds/View" },
			{ "[", group = "Previous" },
			{ "]", group = "Next" },
			-- Built-in multicursor keys that which-key doesn't list yet
			{ "zq", desc = "Multicursor at each {motion}" },
			{ "gQ", desc = "Restore multicursors", mode = "n" },
			{ "]C", desc = "Next multicursor", mode = "n" },
			{ "[C", desc = "Previous multicursor", mode = "n" },
		},
	},
}
