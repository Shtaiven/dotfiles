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

-- Set highlight on search
vim.o.hlsearch = false

-- Hide the command line
vim.go.cmdheight = 0

-- Make line numbers default
vim.wo.number = true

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
vim.wo.signcolumn = "yes"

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
vim.opt.colorcolumn = "100"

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
vim.keymap.set("n", "<leader>cd", "<cmd>cd %:h<cr>", { desc = "[C]hange [D]irectory to current file" })

-- Save
vim.keymap.set({ "n", "i", "v" }, "<C-s>", "<cmd>w<cr>", { desc = "Save file" })

-- Buffer navigation
vim.keymap.set("n", "<S-h>", "<cmd>bprev<cr>", { desc = "Prev buffer" })
vim.keymap.set("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next buffer" })

-- UI toggles
vim.keymap.set("n", "<leader>us", function()
	vim.o.spell = not vim.o.spell
end, { desc = "[U]I toggle [S]pell" })
vim.keymap.set("n", "<leader>uw", function()
	vim.o.wrap = not vim.o.wrap
end, { desc = "[U]I toggle [W]rap" })
vim.keymap.set("n", "<leader>ul", function()
	vim.o.number = not vim.o.number
end, { desc = "[U]I toggle [L]ine numbers" })

-- Quit keymaps
vim.keymap.set("n", "<leader>qq", "<cmd>qa<cr>", { desc = "[Q]uit all" })
vim.keymap.set("n", "<leader>qa", "<cmd>wa|qa<cr>", { desc = "[Q]uit [A]ll & save" })
vim.keymap.set("n", "<leader>qw", "<cmd>q<cr>", { desc = "[Q]uit [W]indow" })
vim.keymap.set("n", "<leader>qz", "<cmd>wq<cr>", { desc = "[Q]uit & save (ZZ)" })
vim.keymap.set("n", "<leader>qx", "<cmd>q!<cr>", { desc = "[Q]uit & discard (ZQ)" })

-- Tab keymaps
vim.keymap.set("n", "<leader>tn", "<cmd>tabnew<cr>", { desc = "[T]ab [N]ew" })
vim.keymap.set("n", "<leader>tc", "<cmd>tabc<cr>", { desc = "[T]ab [C]lose" })
vim.keymap.set("n", "<leader>to", "<cmd>tabonly<cr>", { desc = "[T]ab close [O]thers" })
vim.keymap.set("n", "<leader>tl", "<cmd>tabnext<cr>", { desc = "[T]ab next [L]" })
vim.keymap.set("n", "<leader>th", "<cmd>tabprev<cr>", { desc = "[T]ab prev [H]" })
for i = 1, 9 do
	vim.keymap.set("n", "<leader>t" .. i, "<cmd>tabn " .. i .. "<cr>", { desc = "[T]ab " .. i })
end

-- Buffer keymaps
vim.keymap.set("n", "<leader>bc", "<cmd>bd<cr>", { desc = "[B]uffer [C]lose" })
vim.keymap.set("n", "<leader>bw", "<cmd>w<cr>", { desc = "[B]uffer [W]rite" })
vim.keymap.set("n", "<leader>bx", "<cmd>w|bd<cr>", { desc = "[B]uffer save & close" })

-- Lazy keymaps
vim.keymap.set("n", "<leader>ll", "<cmd>Lazy<cr>", { desc = "[L]azy open" })
vim.keymap.set("n", "<leader>lu", "<cmd>Lazy update<cr>", { desc = "[L]azy [U]pdate" })
vim.keymap.set("n", "<leader>ls", "<cmd>Lazy sync<cr>", { desc = "[L]azy [S]ync" })
vim.keymap.set("n", "<leader>lc", "<cmd>Lazy clean<cr>", { desc = "[L]azy [C]lean" })
-- Artifacts that live outside the plugin repos and so are not covered by `Lazy update`:
-- treesitter parsers (rebuilt on a tree-sitter ABI bump) and the mason registry.
vim.keymap.set("n", "<leader>lt", "<cmd>TSUpdate<cr>", { desc = "[L]azy [T]reesitter update" })
vim.keymap.set("n", "<leader>lm", "<cmd>MasonUpdate<cr>", { desc = "[L]azy [M]ason registry" })
-- mason.nvim has no lazy-load trigger, so `:Mason` exists from startup.
vim.keymap.set("n", "<leader>lM", "<cmd>Mason<cr>", { desc = "[L]azy [M]ason UI" })

-- Window keymaps
vim.keymap.set("n", "<leader>wv", "<C-w>v", { desc = "[W]indow split [V]ertical" })
vim.keymap.set("n", "<leader>wh", "<C-w>s", { desc = "[W]indow split [H]orizontal" })
vim.keymap.set("n", "<leader>wc", "<C-w>c", { desc = "[W]indow [C]lose" })
vim.keymap.set("n", "<leader>wo", "<C-w>o", { desc = "[W]indow close [O]thers" })

-- Diagnostic keymaps
local function diagnostic_jump(count, severity)
	return function()
		vim.diagnostic.jump({ count = count, severity = severity })
	end
end

vim.keymap.set("n", "[d", diagnostic_jump(-1), { desc = "Prev diagnostic" })
vim.keymap.set("n", "]d", diagnostic_jump(1), { desc = "Next diagnostic" })
vim.keymap.set("n", "[e", diagnostic_jump(-1, vim.diagnostic.severity.ERROR), { desc = "Prev error" })
vim.keymap.set("n", "]e", diagnostic_jump(1, vim.diagnostic.severity.ERROR), { desc = "Next error" })
vim.keymap.set("n", "[w", diagnostic_jump(-1, vim.diagnostic.severity.WARN), { desc = "Prev warning" })
vim.keymap.set("n", "]w", diagnostic_jump(1, vim.diagnostic.severity.WARN), { desc = "Next warning" })
vim.keymap.set("n", "<leader>ce", vim.diagnostic.open_float, { desc = "[C]ode [E]rror float" })
vim.keymap.set("n", "<leader>cq", vim.diagnostic.setloclist, { desc = "[C]ode [Q]uickfix list" })
vim.keymap.set("n", "<leader>ci", function()
	vim.diagnostic.config({ virtual_text = not vim.diagnostic.config().virtual_text })
end, { desc = "[C]ode [I]nline diagnostics toggle" })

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
		local ok, stat = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(ev.buf))
		if ok and stat and stat.size > BIG_FILE_BYTES then
			vim.b[ev.buf].big_file = true
		end
	end,
})

-- Registered after lazy.nvim setup, so this runs after both the ftplugin and
-- the treesitter.lua autocmd on the same FileType event.
vim.api.nvim_create_autocmd("FileType", {
	group = big_file_group,
	callback = function(ev)
		if not vim.b[ev.buf].big_file and vim.api.nvim_buf_line_count(ev.buf) > BIG_FILE_LINES then
			vim.b[ev.buf].big_file = true
		end
		if not vim.b[ev.buf].big_file then
			return
		end
		vim.treesitter.stop(ev.buf)
		-- fall back to the ftplugin's indentexpr (e.g. GetLuaIndent())
		vim.bo[ev.buf].indentexpr = ""
	end,
})

-- [[ Highlight on yank ]]
-- See `:help vim.hl.on_yank()`
local highlight_group = vim.api.nvim_create_augroup("YankHighlight", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
	callback = function()
		vim.hl.on_yank()
	end,
	group = highlight_group,
	pattern = "*",
})

-- VSCode settings
if using_vscode then
	local vscode = require("vscode")

	-- use vscode notification subsystem
	vim.notify = vscode.notify

	-- make editor.action.addSelectionToNextFindMatch work correctly in any mode
	vim.keymap.set({ "n", "x", "i" }, "<C-d>", function()
		vscode.with_insert(function()
			vscode.action("editor.action.addSelectionToNextFindMatch")
		end)
	end)

	-- make editor.action.refactor work correctly on the selection and support snippet manipulation after entering VSCode snippet mode
	vim.keymap.set({ "n", "x" }, "<leader>r", function()
		vscode.with_insert(function()
			vscode.action("editor.action.refactor")
		end)
	end)

	-- LSP equivalents
	vim.keymap.set("n", "gd", function()
		vscode.action("editor.action.revealDefinition")
	end, { desc = "[G]oto [D]efinition" })
	vim.keymap.set("n", "gr", function()
		vscode.action("editor.action.goToReferences")
	end, { desc = "[G]oto [R]eferences" })
	vim.keymap.set("n", "gI", function()
		vscode.action("editor.action.goToImplementation")
	end, { desc = "[G]oto [I]mplementation" })
	vim.keymap.set("n", "gD", function()
		vscode.action("editor.action.peekDeclaration")
	end, { desc = "[G]oto [D]eclaration" })
	vim.keymap.set("n", "K", function()
		vscode.action("editor.action.showHover")
	end, { desc = "Hover Documentation" })
	vim.keymap.set("n", "<leader>ca", function()
		vscode.action("editor.action.quickFix")
	end, { desc = "[C]ode [A]ction" })
	vim.keymap.set("n", "<leader>cr", function()
		vscode.action("editor.action.rename")
	end, { desc = "[C]ode [R]ename" })
	vim.keymap.set("n", "<leader>cf", function()
		vscode.action("editor.action.formatDocument")
	end, { desc = "[C]ode [F]ormat" })
	vim.keymap.set("n", "<leader>cl", function()
		vscode.action("workbench.action.showCommands")
	end, { desc = "[C]ommand palette" })

	-- Diagnostics
	vim.keymap.set("n", "]d", function()
		vscode.action("editor.action.marker.nextInFiles")
	end, { desc = "Next diagnostic" })
	vim.keymap.set("n", "[d", function()
		vscode.action("editor.action.marker.prevInFiles")
	end, { desc = "Prev diagnostic" })
	vim.keymap.set("n", "]e", function()
		vscode.action("editor.action.marker.nextInFiles")
	end, { desc = "Next error" })
	vim.keymap.set("n", "[e", function()
		vscode.action("editor.action.marker.prevInFiles")
	end, { desc = "Prev error" })

	-- Find (fzf-lua equivalents)
	vim.keymap.set("n", "<leader><space>", function()
		vscode.action("workbench.action.quickOpen")
	end, { desc = "Find Files" })
	vim.keymap.set("n", "<leader>ff", function()
		vscode.action("workbench.action.quickOpen")
	end, { desc = "[F]ind [F]iles" })
	vim.keymap.set("n", "<leader>fg", function()
		vscode.action("workbench.action.findInFiles")
	end, { desc = "[F]ind by [G]rep" })
	vim.keymap.set("n", "<leader>fw", function()
		vscode.action("workbench.action.findInFiles")
	end, { desc = "[F]ind current [W]ord" })
	vim.keymap.set("n", "<leader>fb", function()
		vscode.action("workbench.action.showAllEditors")
	end, { desc = "[F]ind [B]uffers" })
	vim.keymap.set("n", "<leader>fe", function()
		vscode.action("workbench.view.explorer")
	end, { desc = "[F]ile [E]xplorer" })
	vim.keymap.set("n", "<leader>fd", function()
		vscode.action("workbench.actions.view.problems")
	end, { desc = "[F]ind [D]iagnostics" })
end

-- vim: ts=2 sts=2 sw=2 et
