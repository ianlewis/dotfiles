-- vim:foldmethod=marker:
-- Copyright 2024 Ian Lewis
--
-- Licensed under the Apache License, Version 2.0 (the "License");
-- you may not use this file except in compliance with the License.
-- You may obtain a copy of the License at
--
--      http://www.apache.org/licenses/LICENSE-2.0
--
-- Unless required by applicable law or agreed to in writing, software
-- distributed under the License is distributed on an "AS IS" BASIS,
-- WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
-- See the License for the specific language governing permissions and
-- limitations under the License.

local xdg = require("ianlewis.xdg")

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspConfig", {}),
	callback = function(ev)
		-- These GLOBAL keymaps are created unconditionally when Nvim starts:
		-- * "gra" (Normal and Visual mode) is mapped to
		--   `vim.lsp.buf.code_action()`
		-- * "gri" is mapped to `vim.lsp.buf.implementation()`
		-- * "grn" is mapped to `vim.lsp.buf.rename()`
		-- * "grr" is mapped to `vim.lsp.buf.references()`
		-- * "grt" is mapped to `vim.lsp.buf.type_definition()`
		-- * "gO" is mapped to `vim.lsp.buf.document_symbol()`
		-- * CTRL-S (Insert mode) is mapped to `vim.lsp.buf.signature_help()`
		-- * "an" and "in" (Visual and Operator-pending mode) are mapped to
		--   outer and inner incremental selections, respectively, using
		--   `vim.lsp.buf.selection_range()`

		local bufopts = { buffer = ev.buf }
		-- Jump to definition even if in another file.
		vim.keymap.set("n", "grd", vim.lsp.buf.definition, bufopts)
		vim.keymap.set("n", "K", vim.lsp.buf.hover, bufopts)
		vim.keymap.set("i", "<C-k>", vim.lsp.buf.signature_help, bufopts)
		vim.keymap.set("n", "<leader>f", vim.lsp.buf.format, bufopts)
		vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, bufopts)
	end,
})

-- completion {{{
local cmp = require("cmp")
local cmp_nvim_lsp = require("cmp_nvim_lsp")

cmp.setup({
	sources = {
		{
			name = "nvim_lsp",
		},
	},
	window = {
		completion = cmp.config.window.bordered(),
		documentation = cmp.config.window.bordered(),
	},
	mapping = cmp.mapping.preset.insert({
		-- <C-n> = next
		-- <C-p> = previous
		-- <C-e> = abort
		["<C-b>"] = cmp.mapping.scroll_docs(-4),
		["<C-f>"] = cmp.mapping.scroll_docs(4),
		["<C-Space>"] = cmp.mapping.complete(),
		["<C-e>"] = cmp.mapping.abort(),
		["<CR>"] = cmp.mapping.confirm({ select = true }), -- Accept currently selected item. Set `select` to `false` to only confirm explicitly selected items.
	}),
})

local cmp_capabilities = vim.lsp.config("*", {
	capabilities = cmp_nvim_lsp.default_capabilities(),
})

-- }}}

-- {{{ bash-language-server
-- TODO(#109): Use a local explainshell instance.
-- vim.lsp.config("bashls", {
-- 	settings = {
-- 		bashIde = {
-- 			explainshellEndpoint = "https://explainshell.com",
-- 		},
-- 	},
-- })

vim.lsp.enable("bashls")
-- }}}

-- {{{ cue
vim.lsp.enable("cue")
-- }}}

-- efm-langserver {{{

-- formatters {{{
local bufFormat = require("efmls-configs.formatters.buf")
local prettier = require("efmls-configs.formatters.prettier")
local stylua = require("efmls-configs.formatters.stylua")
local tofuFmt = {
	formatCommand = "tofu fmt -",
	formatStdin = true,
}
-- yamlfmt formatter for Kubernetes manifests (indentless list style)
local yamlfmt_kubernetes_config = xdg.config_home() .. "/yamlfmt/.yamlfmt.kubernetes.yaml"
local yamlfmt_kubernetes = {
	formatCommand = "yamlfmt -conf " .. yamlfmt_kubernetes_config .. " -in",
	formatStdin = true,
}
-- }}}

-- linters {{{
local actionlint = require("efmls-configs.linters.actionlint")
local buf = require("efmls-configs.linters.buf")
local checkmake = require("efmls-configs.linters.checkmake")
local hadolint = require("efmls-configs.linters.hadolint")
local markdownlint = require("efmls-configs.linters.markdownlint")
local selene = require("efmls-configs.linters.selene")
local stylelint = require("efmls-configs.linters.stylelint")
local yamllint = require("efmls-configs.linters.yamllint")

-- yamllint linter for Kubernetes manifests using Kubernetes-specific config
local yamllint_kubernetes = vim.deepcopy(yamllint)
local yamllint_kubernetes_config = xdg.config_home() .. "/yamllint/config.kubernetes.yaml"
yamllint_kubernetes.lintCommand = "yamllint --format parsable --config-file " .. yamllint_kubernetes_config .. " -"

markdownlint.rootMarkers = {
	".git/",
	".markdownlintignore",
	".markdownlint.json",
	".markdownlint.yaml",
	".markdownlint.yml",
}

-- {{{ Warning-level todos (TODO, FIXME, BUG, HACK, XXX, etc.)
local todos = {
	prefix = "todos",
	lintCommand = "todos",
	lintStdin = false,
	lintIgnoreExitCode = true,
	lintSeverity = 2, -- 2 = warning
	lintFormats = {
		"%f:%l:%m",
	},
}
-- }}}

-- {{{ Info-level todos (NOTE, INFO, PERF, OPTIMIZE, TEST)
local todos_note = {
	prefix = "todos",
	lintCommand = "todos --todo-types NOTE,Note,note,INFO,Info,info,PERF,Perf,perf,OPTIM,Optim,optim,OPTIMIZE,Optimize,optimize,TEST,Test,test",
	lintStdin = false,
	lintIgnoreExitCode = true,
	lintSeverity = 3, -- 3 = info
	lintFormats = {
		"%f:%l:%m",
	},
}
-- }}}

-- }}}

vim.lsp.config("efm", {
	init_options = { documentFormatting = true },
	settings = {
		rootMarkers = { ".git/" },

		languages = {
			-- NOTE: Go is handled by gopls server.
			--       golangci-lint isn't used because I usually have specific
			--       configuration per-project and checks analysis tools built
			--       into gopls are usually good enough for normal editing.
			sh = { todos, todos_note },
			bash = { todos, todos_note },
			codeowners = { todos, todos_note },
			conf = { todos, todos_note },
			css = { prettier, stylelint, todos, todos_note },
			dockerfile = { hadolint, todos, todos_note },
			gitignore = { todos, todos_note },
			go = { todos, todos_note },
			html = { prettier, todos, todos_note },
			javascript = { prettier, todos, todos_note },
			json = { prettier, todos, todos_note },
			json5 = { prettier, todos, todos_note },
			markdown = { prettier, markdownlint, todos, todos_note },
			make = { checkmake, todos, todos_note },
			-- NOTE: The @shopify/prettier-plugin-liquid plugin is required in
			-- the target project. Install it with:
			--
			--	 npm install --save-dev @shopify/prettier-plugin-liquid
			--
			-- Add the following to the project's
			-- package.json:
			--
			--   {
			--     "prettier": {
			--       "plugins": [
			--         "@shopify/prettier-plugin-liquid"
			--       ]
			--     }
			--   }
			--
			liquid = { prettier, todos, todos_note },
			lua = { stylua, selene, todos, todos_note },
			-- TODO(github.com/ianlewis/todos/issues/1847): add support for todos in proto files.
			proto = { bufFormat, buf },
			python = { todos, todos_note },
			rust = { todos, todos_note },
			scss = { prettier, stylelint, todos, todos_note },
			terraform = { tofuFmt, todos, todos_note },
			typescript = { prettier, todos, todos_note },
			yaml = { prettier, yamllint, todos, todos_note },
			["yaml.ghaction"] = { prettier, actionlint, yamllint, todos, todos_note },
			["yaml.kubernetes"] = { yamlfmt_kubernetes, yamllint_kubernetes, todos, todos_note },
		},
	},
})

vim.lsp.enable("efm")
-- }}}

-- eslint-language-server {{{
vim.lsp.config("eslint", {
	on_attach = function(client, bufnr)
		-- Fix all fixable problems on write.
		vim.api.nvim_create_autocmd("BufWritePre", {
			buffer = bufnr,
			callback = function(_)
				client:request_sync("workspace/executeCommand", {
					command = "eslint.applyAllFixes",
					arguments = {
						{
							uri = vim.uri_from_bufnr(bufnr),
							version = vim.lsp.util.buf_versions[bufnr],
						},
					},
				}, nil, bufnr)
			end,
		})
	end,
})

vim.lsp.enable("eslint")
-- }}}

-- gopls {{{
vim.lsp.config("gopls", {
	filetypes = {
		"go",
		"gomod",
		"gowork",
		"gotmpl",
	},
	settings = {
		gopls = {
			analyses = {
				shadow = true,
				useany = true,
			},
			-- NOTE: The staticcheck setting is experimental and may be
			-- deleted.
			-- https://github.com/golang/tools/blob/master/gopls/doc/settings.md#staticcheck-bool
			staticcheck = true,
			gofumpt = true,
		},
	},
})

vim.lsp.enable("gopls")
-- }}}

-- harper {{{
vim.lsp.enable("harper_ls")
-- }}}

-- lua_ls {{{
vim.lsp.config("lua_ls", {
	on_attach = function(client)
		-- Disable the documentFormattingProvider for lua-ls
		-- This disable CppCXY/EmmyLuaCodeStyle in favor of stylua via
		-- efm-langserver.
		client.server_capabilities.documentFormattingProvider = false
	end,
	on_init = function(client)
		if client.workspace_folders then
			local path = client.workspace_folders[1].name
			if
				path ~= vim.fn.stdpath("config")
				and (vim.uv.fs_stat(path .. "/.luarc.json") or vim.uv.fs_stat(path .. "/.luarc.jsonc"))
			then
				return
			end
		end

		client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua, {
			runtime = {
				-- Tell the language server which version of Lua you're using
				-- (most likely LuaJIT in the case of Neovim)
				version = "LuaJIT",
			},
			-- Make the server aware of Neovim runtime files
			workspace = {
				checkThirdParty = false,
				library = {
					vim.env.VIMRUNTIME,
					"${3rd}/luv/library", -- for vim.uv
					-- Depending on the usage, you might want to add additional
					-- paths here.
					-- "${3rd}/busted/library",
				},
				-- or pull in all of 'runtimepath'. NOTE: this is a lot slower
				-- and will cause issues when working on your own configuration
				-- (see https://github.com/neovim/nvim-lspconfig/issues/3189)
				-- library = vim.api.nvim_get_runtime_file("", true)
			},
		})
	end,
	settings = {
		Lua = {},
	},
})

vim.lsp.enable("lua_ls")
-- }}}

--{{{ pylsp
vim.lsp.config("pylsp", {
	settings = {
		pylsp = {
			plugins = {
				-- `pycodestyle`, `pyflakes`, `mccabe`, `autopep8`, and `yapf`
				-- are disabled by ruff.
				ruff = {
					enabled = true,
					-- Enable all rules and exclude rules explicitly.
					-- https://docs.astral.sh/ruff/rules/
					select = { "ALL" },
					-- Rules that are marked as fixable by ruff that should be
					-- fixed when running `textDocument/formatting`.
					format = { "I" },
					-- Ignore `flake8-fixme` rules. These are handled by
					-- `todos`.
					ignore = { "FIX" },
				},
			},
		},
	},
})

vim.lsp.enable("pylsp")
--}}}

-- ruby-lsp {{{
vim.lsp.config("ruby_lsp", {
	capabilities = cmp_capabilities,
	-- Adapted from nvim-lspconfig. Runs ruby-lsp in current project directory
	-- rather than PWD.
	cmd = function(dispatchers, config)
		local spawn_params = {
			cwd = config and (config.cmd_cwd or config.root_dir) or nil,
			env = {
				BUNDLE_GEMFILE = xdg.data_home() .. "/dotfiles/rbenv/Gemfile",
			},
		}

		return vim.lsp.rpc.start(
			{ xdg.data_home() .. "/rbenv/shims/bundle", "exec", "ruby-lsp" },
			dispatchers,
			spawn_params
		)
	end,
	init_options = {
		formatter = "standard",
		linters = { "standard" },
	},
})

vim.lsp.enable("ruby_lsp")
-- }}}

-- rust-analyzer {{{
vim.lsp.config("rust_analyzer", {
	capabilities = cmp_capabilities,
	settings = {
		["rust-analyzer"] = {
			check = {
				-- Use clippy instead of check for more suggestions.
				command = "clippy",
			},
		},
	},
})

vim.lsp.enable("rust_analyzer")
-- }}}

-- {{{ typescript-language-server
vim.lsp.enable("ts_ls")
-- }}}
