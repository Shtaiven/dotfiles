return {
	{
		"neovim/nvim-lspconfig",
		cond = not vim.g.vscode,
		dependencies = {
			"williamboman/mason.nvim",
			"williamboman/mason-lspconfig.nvim",
			"j-hui/fidget.nvim",
		},
		config = function()
			local servers = {
				bashls = {},
				clangd = {},
				neocmake = {},
				jsonls = {},
				ruff = {},
				rust_analyzer = {},
				stylua = {},
				taplo = {},
				ts_ls = {},
				yamlls = {},
				lua_ls = {
					Lua = {
						workspace = { checkThirdParty = false },
						telemetry = { enable = false },
					},
				},
			}

			local function on_attach(bufnr)
				local fzf = require("fzf-lua")
				local function nmap(keys, func, desc)
					vim.keymap.set("n", keys, func, { buffer = bufnr, desc = desc })
				end

				nmap("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
				nmap("<leader>ca", vim.lsp.buf.code_action, "Code action")
				nmap("<leader>cl", "<cmd>checkhealth vim.lsp<cr>", "Language server info")

				nmap("gd", vim.lsp.buf.definition, "Go to definition")
				nmap("grr", fzf.lsp_references, "Find references")
				nmap("gI", vim.lsp.buf.implementation, "Go to implementation")
				nmap("gy", vim.lsp.buf.type_definition, "Go to type definition")
				nmap("<leader>ss", fzf.lsp_document_symbols, "Symbols in this file")
				nmap("<leader>sS", fzf.lsp_workspace_symbols, "Symbols in workspace")

				nmap("K", function()
					vim.lsp.buf.hover({ border = "rounded" })
				end, "Hover documentation")
				nmap("<leader>ck", function()
					vim.lsp.buf.signature_help({ border = "rounded" })
				end, "Signature help")

				nmap("gD", vim.lsp.buf.declaration, "Go to declaration")

				nmap("<leader>uh", function()
					vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr }), { bufnr = bufnr })
				end, "Toggle inlay hints")

				nmap("<leader>cf", vim.lsp.buf.format, "Format file")
				vim.api.nvim_buf_create_user_command(bufnr, "Format", function()
					vim.lsp.buf.format()
				end, { desc = "Format current buffer with LSP" })
			end

			require("mason-lspconfig").setup({
				ensure_installed = vim.tbl_keys(servers),
			})

			vim.lsp.config("*", {
				capabilities = require("cmp_nvim_lsp").default_capabilities(
					vim.lsp.protocol.make_client_capabilities()
				),
			})

			vim.api.nvim_create_autocmd("LspAttach", {
				callback = function(args)
					on_attach(args.buf)
				end,
			})

			for server_name, server_settings in pairs(servers) do
				if next(server_settings) ~= nil then
					vim.lsp.config(server_name, { settings = server_settings })
				end
			end

			-- lua_ls formats differently from the stylua server, so leave formatting to stylua
			vim.lsp.config("lua_ls", {
				on_init = function(client)
					client.server_capabilities.documentFormattingProvider = false
					client.server_capabilities.documentRangeFormattingProvider = false
				end,
			})

			-- Installed with pixi rather than Mason, so it isn't in `servers`
			vim.lsp.enable("ty")

			require("fidget").setup({
				notification = {
					window = {
						winblend = 0,
						border = "rounded",
					},
				},
			})
		end,
	},
	{
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/love2d/library", words = { "love%." } },
			},
		},
	},
}
