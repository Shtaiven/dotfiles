return {
	{
		"stevearc/conform.nvim",
		cond = not vim.g.vscode,
		dependencies = { "williamboman/mason.nvim" },
		opts = {
			format_on_save = {
				timeout_ms = 500,
				lsp_format = "fallback",
			},
		},
	},
	{
		"williamboman/mason.nvim",
		cond = not vim.g.vscode,
		-- NOTE: mason.nvim has no `ensure_installed` option (that is mason-lspconfig
		-- for servers / mason-tool-installer for everything else). Formatters added to
		-- conform's `formatters_by_ft` must be installed by hand: `:MasonInstall <tool>`.
		opts = {
			ui = {
				border = "rounded",
			},
		},
	},
}
