-- Parsers are compiled at install time (needs the `tree-sitter` CLI and a C compiler)
local ensure_installed = {
	"bash",
	"c",
	"cmake",
	"cpp",
	"go",
	"json",
	"lua",
	"python",
	"rust",
	"toml",
	"typescript",
	"vim",
	"vimdoc",
	"yaml",
}

-- Treesitter is the dominant cost on large buffers: on an 80k-line file a cold
-- open measured ~740ms and a post-edit reparse of just the visible window ~206ms.
-- Regex syntax costs ~0.13ms/line instead, so it takes over above either limit.
local BIG_FILE_BYTES = 1024 * 1024
local BIG_FILE_LINES = 20000

local function is_big_file(buf)
	local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(buf))
	return (stat and stat.size > BIG_FILE_BYTES) or vim.api.nvim_buf_line_count(buf) > BIG_FILE_LINES
end

return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false, -- the main branch does not support lazy-loading
		build = ":TSUpdate",
		config = function()
			-- install() is async and a no-op for already-installed parsers
			require("nvim-treesitter").install(ensure_installed)

			-- Enable highlighting per buffer. The main
			-- branch does NOT auto-enable anything; we start treesitter for any
			-- buffer whose filetype has an installed parser.
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("treesitter_setup", { clear = true }),
				callback = function(ev)
					if is_big_file(ev.buf) then
						-- Neovim's lua/markdown/help/query ftplugins have already started treesitter.
						-- Stop it right here: deferred, the parse would already have been paid for.
						vim.treesitter.stop(ev.buf)
						return
					end
					-- pcall: vim.treesitter.start() errors if no parser for this filetype
					pcall(vim.treesitter.start, ev.buf)
				end,
			})

			-- `build = ":TSUpdate"` only fires when lazy sees the plugin itself as
			-- dirty, so parsers go stale when Neovim bumps the tree-sitter ABI
			-- without the plugin moving. Re-run it after every update/sync.
			vim.api.nvim_create_autocmd("User", {
				pattern = { "LazyUpdate", "LazySync" },
				group = vim.api.nvim_create_augroup("treesitter_after_lazy", { clear = true }),
				callback = function()
					vim.cmd("TSUpdate")
				end,
			})
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		config = function()
			require("nvim-treesitter-textobjects").setup({
				select = { lookahead = true },
			})

			local select = require("nvim-treesitter-textobjects.select")
			local swap = require("nvim-treesitter-textobjects.swap")
			local move = require("nvim-treesitter-textobjects.move")

			-- select
			local selects = {
				aa = "@parameter.outer",
				ia = "@parameter.inner",
				af = "@function.outer",
				["if"] = "@function.inner",
				ac = "@class.outer",
				ic = "@class.inner",
			}
			for lhs, capture in pairs(selects) do
				vim.keymap.set({ "x", "o" }, lhs, function()
					select.select_textobject(capture)
				end, { desc = "Select " .. capture })
			end

			-- swap
			vim.keymap.set("n", "<leader>cp", function()
				swap.swap_next("@parameter.inner")
			end, { desc = "Swap parameter with next" })
			vim.keymap.set("n", "<leader>cP", function()
				swap.swap_previous("@parameter.inner")
			end, { desc = "Swap parameter with previous" })

			-- move
			local moves = {
				goto_next_start = { ["]m"] = "@function.outer", ["]]"] = "@class.outer" },
				goto_next_end = { ["]M"] = "@function.outer", ["]["] = "@class.outer" },
				goto_previous_start = { ["[m"] = "@function.outer", ["[["] = "@class.outer" },
				goto_previous_end = { ["[M"] = "@function.outer", ["[]"] = "@class.outer" },
			}
			for fn, maps in pairs(moves) do
				for lhs, capture in pairs(maps) do
					vim.keymap.set({ "n", "x", "o" }, lhs, function()
						move[fn](capture)
					end, { desc = fn .. " " .. capture })
				end
			end
		end,
	},
}
