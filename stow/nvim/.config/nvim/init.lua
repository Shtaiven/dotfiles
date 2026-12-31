-- Set <space> as the leader key (must happen before lazy.nvim setup)
-- See `:help mapleader`
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable",
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

-- Setup lazy.nvim (auto-imports lua/plugins/*.lua)
require("lazy").setup("plugins", {
	ui = {
		border = "rounded",
		backdrop = 100,
	},
})

local using_vscode = vim.g.vscode ~= nil

-- [[ Setting options ]]
-- See `:help vim.o`

-- Don't keep search matches highlighted
vim.o.hlsearch = false

-- Hide the command line
vim.go.cmdheight = 0

-- Make line numbers default
vim.o.number = true

-- Show relative line numbers
vim.o.relativenumber = true

-- Enable mouse mode
vim.o.mouse = "a"

-- Enable break indent
vim.o.breakindent = true

-- Save undo history
vim.o.undofile = true

-- Case insensitive searching UNLESS /C or capital in search
vim.o.ignorecase = true
vim.o.smartcase = true

-- Decrease update time
vim.o.updatetime = 250
vim.o.signcolumn = "yes"

-- Set colorscheme options
vim.o.termguicolors = true

-- Set completeopt to have a better completion experience
vim.o.completeopt = "menuone,noselect"

-- Set vim to always use system clipboard if available for y, p, etc.
-- Deferred to avoid slow clipboard provider detection blocking startup
vim.schedule(function()
	vim.o.clipboard = "unnamedplus"
end)

-- Remove mode from command line (already shown in lualine)
vim.o.showmode = using_vscode

-- Show a line for max line length
vim.o.colorcolumn = "100"

-- Default indentation: 4 spaces (vim-sleuth overrides per file when it can detect)
vim.o.expandtab = true
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.softtabstop = 4

-- [[ Basic Keymaps ]]

-- Keymaps for better default experience
-- See `:help vim.keymap.set()`
vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true })

-- Remap for dealing with word wrap
vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- Rounded borders for LSP floating windows. Hover/signature borders are passed
-- at the call site now (see the K and <leader>ck maps in lua/plugins/lsp.lua);
-- vim.lsp.with() is deprecated.
vim.diagnostic.config({
	float = { border = "rounded" },
	-- vim.diagnostic.jump() has no float-on-arrival of its own, unlike the
	-- goto_next()/goto_prev() it replaces; this restores it for every jump.
	jump = {
		on_jump = function(_, bufnr)
			vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
		end,
	},
})

-- Change directory to current file
vim.keymap.set("n", "<leader>fd", "<cmd>cd %:h<cr>", { desc = "Change directory to this file's folder" })

-- Save
vim.keymap.set({ "n", "i", "v" }, "<C-s>", "<cmd>w<cr>", { desc = "Save file" })

-- Buffer navigation
vim.keymap.set("n", "<S-h>", "<cmd>bprev<cr>", { desc = "Previous buffer" })
vim.keymap.set("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next buffer" })

-- UI toggles
vim.keymap.set("n", "<leader>us", function()
	vim.o.spell = not vim.o.spell
end, { desc = "Toggle spelling" })
vim.keymap.set("n", "<leader>uw", function()
	vim.o.wrap = not vim.o.wrap
end, { desc = "Toggle line wrap" })
vim.keymap.set("n", "<leader>ul", function()
	local show = not vim.o.number
	vim.o.number = show
	vim.o.relativenumber = show
end, { desc = "Toggle line numbers" })
vim.keymap.set("n", "<leader>ud", function()
	vim.diagnostic.config({ virtual_text = not vim.diagnostic.config().virtual_text })
end, { desc = "Toggle inline diagnostics" })

-- Quit keymaps
vim.keymap.set("n", "<leader>qq", "<cmd>qa<cr>", { desc = "Quit all" })
vim.keymap.set("n", "<leader>qa", "<cmd>wa|qa<cr>", { desc = "Save all and quit" })
vim.keymap.set("n", "<leader>qX", "<cmd>qa!<cr>", { desc = "Quit all and discard changes" })

-- Tab keymaps
vim.keymap.set("n", "<leader>tn", "<cmd>tabnew<cr>", { desc = "New tab" })
vim.keymap.set("n", "<leader>tc", "<cmd>tabc<cr>", { desc = "Close tab" })
vim.keymap.set("n", "<leader>to", "<cmd>tabonly<cr>", { desc = "Close other tabs" })
vim.keymap.set("n", "<leader>tl", "<cmd>tabnext<cr>", { desc = "Next tab" })
vim.keymap.set("n", "<leader>th", "<cmd>tabprev<cr>", { desc = "Previous tab" })
for i = 1, 9 do
	vim.keymap.set("n", "<leader>t" .. i, "<cmd>tabn " .. i .. "<cr>", { desc = "Go to tab " .. i })
end

-- Buffer keymaps
vim.keymap.set("n", "<leader>bc", "<cmd>bd<cr>", { desc = "Close buffer" })
vim.keymap.set("n", "<leader>bw", "<cmd>w<cr>", { desc = "Save buffer" })
vim.keymap.set("n", "<leader>bz", "<cmd>w|bd<cr>", { desc = "Save and close buffer" })
vim.keymap.set("n", "<leader>bn", "<cmd>enew<cr>", { desc = "New buffer" })
vim.keymap.set("n", "<leader>bl", "<cmd>bnext<cr>", { desc = "Next buffer" })
vim.keymap.set("n", "<leader>bh", "<cmd>bprev<cr>", { desc = "Previous buffer" })
vim.keymap.set("n", "<leader>bb", "<cmd>b#<cr>", { desc = "Last used buffer" })
vim.keymap.set("n", "<leader>bo", function()
	local current = vim.api.nvim_get_current_buf()
	for _, buf in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
		if buf.bufnr ~= current and buf.changed == 0 then
			vim.cmd.bdelete(buf.bufnr)
		end
	end
end, { desc = "Close other buffers (keeps unsaved)" })
-- Positions match the numbers in lualine's tabline. Hidden from which-key because
-- lua/plugins/which-key.lua lists the open buffers under these keys instead.
for i = 1, 9 do
	vim.keymap.set("n", "<leader>b" .. i, "<cmd>LualineBuffersJump! " .. i .. "<cr>", { desc = "which_key_ignore" })
end

-- Lazy keymaps
vim.keymap.set("n", "<leader>ll", "<cmd>Lazy<cr>", { desc = "Open Lazy" })
vim.keymap.set("n", "<leader>lu", "<cmd>Lazy update<cr>", { desc = "Update plugins" })
vim.keymap.set("n", "<leader>ls", "<cmd>Lazy sync<cr>", { desc = "Sync plugins (install, clean, update)" })
vim.keymap.set("n", "<leader>lc", "<cmd>Lazy clean<cr>", { desc = "Remove unused plugins" })
-- Artifacts that live outside the plugin repos and so are not covered by `Lazy update`:
-- treesitter parsers (rebuilt on a tree-sitter ABI bump) and the mason registry.
vim.keymap.set("n", "<leader>lt", "<cmd>TSUpdate<cr>", { desc = "Update Treesitter parsers" })
vim.keymap.set("n", "<leader>lm", "<cmd>MasonUpdate<cr>", { desc = "Update Mason registry" })
-- mason.nvim has no lazy-load trigger, so `:Mason` exists from startup.
vim.keymap.set("n", "<leader>lM", "<cmd>Mason<cr>", { desc = "Open Mason" })

-- Window keymaps
vim.keymap.set("n", "<leader>wv", "<C-w>v", { desc = "Split window side by side" })
vim.keymap.set("n", "<leader>ws", "<C-w>s", { desc = "Split window top and bottom" })
vim.keymap.set("n", "<leader>wc", "<C-w>c", { desc = "Close window" })
vim.keymap.set("n", "<leader>wo", "<C-w>o", { desc = "Close other windows" })

-- Diagnostic keymaps
local function diagnostic_jump(count, severity)
	return function()
		vim.diagnostic.jump({ count = count, severity = severity })
	end
end

vim.keymap.set("n", "[d", diagnostic_jump(-1), { desc = "Previous diagnostic" })
vim.keymap.set("n", "]d", diagnostic_jump(1), { desc = "Next diagnostic" })
vim.keymap.set("n", "[e", diagnostic_jump(-1, vim.diagnostic.severity.ERROR), { desc = "Previous error" })
vim.keymap.set("n", "]e", diagnostic_jump(1, vim.diagnostic.severity.ERROR), { desc = "Next error" })
vim.keymap.set("n", "[w", diagnostic_jump(-1, vim.diagnostic.severity.WARN), { desc = "Previous warning" })
vim.keymap.set("n", "]w", diagnostic_jump(1, vim.diagnostic.severity.WARN), { desc = "Next warning" })
vim.keymap.set("n", "<leader>xe", vim.diagnostic.open_float, { desc = "Show diagnostic under cursor" })
vim.keymap.set("n", "<leader>xl", vim.diagnostic.setloclist, { desc = "Send diagnostics to location list" })

-- [[ Large file guard ]]
-- Treesitter is the dominant cost on large buffers: on an 80k-line file a cold
-- open measured ~740ms and a post-edit reparse of just the visible window ~206ms.
-- Regex syntax costs ~0.13ms/line instead, so over the threshold we hand
-- highlighting back to it. `vim.treesitter.stop()` re-fires the `syntaxset`
-- FileType autocmd, which restores regex syntax for us.
--
-- This MUST be synchronous. Deferring it (vim.schedule/defer_fn) measures the
-- same as no guard at all, because the parse has already been paid by then.
--
-- Two paths start treesitter and both need covering:
--   1. lua/plugins/treesitter.lua's own FileType autocmd (checks big_file itself)
--   2. Neovim's runtime ftplugins for lua/markdown/help/query, which call
--      vim.treesitter.start() directly -- stop() below undoes those.
local big_file_group = vim.api.nvim_create_augroup("BigFile", { clear = true })
local BIG_FILE_BYTES = 1024 * 1024
local BIG_FILE_LINES = 20000

-- Size is all we can check before the buffer is read; the line count is a
-- fallback for many-short-lines files that slip under the byte limit.
vim.api.nvim_create_autocmd("BufReadPre", {
	group = big_file_group,
	callback = function(ev)
		local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(ev.buf))
		if stat and stat.size > BIG_FILE_BYTES then
			vim.b[ev.buf].big_file = true
		end
	end,
})

-- Registered after lazy.nvim setup, so this runs after both the ftplugin and
-- the treesitter.lua autocmd on the same FileType event.
vim.api.nvim_create_autocmd("FileType", {
	group = big_file_group,
	callback = function(ev)
		if not (vim.b[ev.buf].big_file or vim.api.nvim_buf_line_count(ev.buf) > BIG_FILE_LINES) then
			return
		end
		vim.b[ev.buf].big_file = true
		vim.treesitter.stop(ev.buf)
		-- fall back to the ftplugin's indentexpr (e.g. GetLuaIndent())
		vim.bo[ev.buf].indentexpr = ""
	end,
})

-- [[ Highlight on yank ]]
-- See `:help vim.hl.hl_op()`
vim.api.nvim_create_autocmd("TextYankPost", {
	group = vim.api.nvim_create_augroup("YankHighlight", { clear = true }),
	callback = function()
		vim.hl.hl_op()
	end,
})

-- VSCode settings
if using_vscode then
	local vscode = require("vscode")
	local function action(name)
		return function()
			vscode.action(name)
		end
	end
	local function action_in_insert(name)
		return function()
			vscode.with_insert(function()
				vscode.action(name)
			end)
		end
	end

	-- use vscode notification subsystem
	vim.notify = vscode.notify

	-- make editor.action.addSelectionToNextFindMatch work correctly in any mode
	vim.keymap.set({ "n", "x", "i" }, "<C-d>", action_in_insert("editor.action.addSelectionToNextFindMatch"))

	-- make editor.action.refactor work correctly on the selection and support snippet manipulation after entering VSCode snippet mode
	vim.keymap.set({ "n", "x" }, "<leader>r", action_in_insert("editor.action.refactor"))

	for _, m in ipairs({
		-- LSP equivalents
		{ "gd", "editor.action.revealDefinition", "Go to definition" },
		{ "grr", "editor.action.goToReferences", "Find references" },
		{ "gI", "editor.action.goToImplementation", "Go to implementation" },
		{ "gD", "editor.action.peekDeclaration", "Go to declaration" },
		{ "K", "editor.action.showHover", "Hover documentation" },
		{ "<leader>ca", "editor.action.quickFix", "Code action" },
		{ "<leader>cr", "editor.action.rename", "Rename symbol" },
		{ "<leader>cf", "editor.action.formatDocument", "Format file" },
		{ "<leader>cl", "workbench.action.showCommands", "Command palette" },
		-- Diagnostics
		{ "]d", "editor.action.marker.nextInFiles", "Next diagnostic" },
		{ "[d", "editor.action.marker.prevInFiles", "Previous diagnostic" },
		{ "]e", "editor.action.marker.nextInFiles", "Next error" },
		{ "[e", "editor.action.marker.prevInFiles", "Previous error" },
		-- Find (fzf-lua equivalents)
		{ "<leader><space>", "workbench.action.quickOpen", "Find files" },
		{ "<leader>ff", "workbench.action.quickOpen", "Find files" },
		{ "<leader>sg", "workbench.action.findInFiles", "Grep in project" },
		{ "<leader>sw", "workbench.action.findInFiles", "Word under cursor" },
		{ "<leader>fb", "workbench.action.showAllEditors", "Open buffers" },
		{ "<leader>fe", "workbench.view.explorer", "File explorer" },
		{ "<leader>fr", "workbench.action.openRecent", "Recent files" },
		{ "<leader>/", "actions.find", "Search in this file" },
		{ "<leader>sk", "workbench.action.openGlobalKeybindings", "Keymaps" },
		{ "<leader>xx", "workbench.actions.view.problems", "All diagnostics" },
		-- Git (fugitive and fzf-lua equivalents)
		{ "<leader>gs", "workbench.view.scm", "Git status" },
		{ "<leader>go", "git.checkout", "Check out git branch" },
		{ "<leader>gza", "git.stashApply", "Apply git stash" },
	}) do
		vim.keymap.set("n", m[1], action(m[2]), { desc = m[3] })
	end
	for i = 1, 9 do
		vim.keymap.set(
			"n",
			"<leader>b" .. i,
			action("workbench.action.openEditorAtIndex" .. i),
			{ desc = "Go to buffer " .. i }
		)
	end
end
