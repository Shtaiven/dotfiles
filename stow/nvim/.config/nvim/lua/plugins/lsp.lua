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
					vim.keymap.set("n", keys, func, { buffer = bufnr, desc = "LSP: " .. desc })
				end

				nmap("<leader>cr", vim.lsp.buf.rename, "[C]ode [R]ename")
				nmap("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction")
				nmap("<leader>cl", "<cmd>LspInfo<cr>", "[C]ode [L]SP info")

				nmap("gd", vim.lsp.buf.definition, "[G]oto [D]efinition")
				nmap("gr", fzf.lsp_references, "[G]oto [R]eferences")
				nmap("gI", vim.lsp.buf.implementation, "[G]oto [I]mplementation")
				nmap("<leader>D", vim.lsp.buf.type_definition, "Type [D]efinition")
				nmap("<leader>cs", fzf.lsp_document_symbols, "[C]ode [S]ymbols")
				nmap("<leader>ws", fzf.lsp_workspace_symbols, "[W]orkspace [S]ymbols")

				nmap("K", function()
					vim.lsp.buf.hover({ border = "rounded" })
				end, "Hover Documentation")
				nmap("<leader>ck", function()
					vim.lsp.buf.signature_help({ border = "rounded" })
				end, "[C]ode Signature Help")

				nmap("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
				nmap("<leader>wa", vim.lsp.buf.add_workspace_folder, "[W]orkspace [A]dd Folder")
				nmap("<leader>wr", vim.lsp.buf.remove_workspace_folder, "[W]orkspace [R]emove Folder")
				nmap("<leader>wl", function()
					print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
				end, "[W]orkspace [L]ist Folders")

				nmap("<leader>ch", function()
					vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr }), { bufnr = bufnr })
				end, "[C]ode Inlay [H]ints")

				nmap("<leader>cf", vim.lsp.buf.format, "[C]ode [F]ormat")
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
