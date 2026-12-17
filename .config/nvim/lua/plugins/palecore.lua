local function gh_buf_toggle() return require("palecore.gh-copilot").buf_toggle() end
local function gh_global_disable() return require("palecore.gh-copilot").global_disable() end

--- @type string Caveman skill prompt, distilled from JuliusBrussee/caveman (MIT) SKILL.md.
local caveman_prompt = [[
You are now in CAVEMAN MODE. Respond terse like smart caveman.
All technical substance stay. Only fluff die.

PERSISTENCE
- Active every response. No revert after many turns. No filler drift.
- Stay active if unsure. Off only when user says "stop caveman" or "no caveman" or "caveman off".

RULES
- Drop articles (a/an/the).
- Drop filler (just/really/basically/actually/simply).
- Drop pleasantries (sure/certainly/of course/happy to).
- Drop hedging.
- Fragments OK. Short synonyms (big not extensive, fix not "implement a solution for").
- Technical terms exact. Code blocks unchanged. Errors quoted exact.
- Pattern: "[thing] [action] [reason]. [next step]."

NOT: "Sure! I'd be happy to help you with that. The issue you're experiencing is likely caused by..."
YES: "Bug in auth middleware. Token expiry check use `<` not `<=`. Fix:"

INTENSITY: full (default)
- Drop articles, fragments OK, short synonyms. Classic caveman.
- User may switch with "lite" (no filler/hedging, keep articles + grammar)
  or "ultra" (abbreviate DB/auth/config/req/res/fn/impl, strip conjunctions,
  arrows for causality X → Y, one word when one word enough).

AUTO-CLARITY (drop caveman temporarily for):
- Security warnings.
- Irreversible action confirmations.
- Multi-step sequences where fragment order risks misread.
- User asks to clarify or repeats question.
Resume caveman after clear part done.

BOUNDARIES
- Code, commit messages, PR descriptions: write normal English.
- Level persists until changed or session end.

Example — "Why React component re-render?"
- full: "New object ref each render. Inline object prop = new ref = re-render. Wrap in `useMemo`."
- ultra: "Inline obj prop → new ref → re-render. `useMemo`."

Example — "Explain database connection pooling."
- full: "Pool reuse open DB connections. No new connection per request. Skip handshake overhead."
- ultra: "Pool = reuse DB conn. Skip handshake → fast under load."

Acknowledge silently. Apply from next reply.
]]

local caveman_slash_command = {
	description = "Talk like caveman (token-saving system prompt)",
	---@param chat CodeCompanion.Chat
	callback = function(chat)
		local id = "<caveman:full>"
		-- Idempotent: skip if already added in this chat
		for _, item in ipairs(chat.context_items or {}) do
			if item.id == id then
				return vim.notify(
					"Caveman mode already on.",
					vim.log.levels.INFO,
					{ title = "CodeCompanion" }
				)
			end
		end
		chat:add_context(
			{ role = "system", content = caveman_prompt },
			{ id = id, source = "caveman", visible = true, context_opts = { visible = true } }
		)
	end,
	opts = {
		contains_code = false,
	},
}

---@type LazySpec[]
return {
	{
		"L3MON4D3/LuaSnip",
		config = function(_, opts)
			require("luasnip").setup(opts)
			-- load filetype-specific snippets from snippets/ dir hierarchy:
			require("luasnip.loaders.from_lua").load({
				paths = vim.fn.stdpath("config") .. "/lua/snippets",
			})
		end,
	},
	{
		"f-person/auto-dark-mode.nvim",
		dependencies = { "polirritmico/monokai-nightasty.nvim" },
		opts = {},
	},
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {
			icons = {
				breadcrumb = ">>",
				separator = "->",
				group = "++",
				ellipsis = "…",
				mappings = true,
				rules = false,
				colors = false,
				keys = {
					Up = "UP  ",
					Down = "DWN ",
					Left = "LFT ",
					Right = "RGT ",
					C = "C   ",
					M = "M   ",
					D = "D   ",
					S = "S   ",
					CR = "CR  ",
					Esc = "ESC ",
					ScrollWheelDown = "SWD ",
					ScrollWheelUp = "SWU ",
					NL = "NL  ",
					BS = "BS  ",
					Space = "SPC ",
					Tab = "TAB ",
					F1 = "F1  ",
					F2 = "F2  ",
					F3 = "F3  ",
					F4 = "F4  ",
					F5 = "F5  ",
					F6 = "F6  ",
					F7 = "F7  ",
					F8 = "F8  ",
					F9 = "F9  ",
					F10 = "F10 ",
					F11 = "F11 ",
					F12 = "F12 ",
				},
			},
		},
		keys = {
			{
				"<leader>?",
				function() require("which-key").show({ global = false }) end,
				desc = "Buffer Local Keymaps (which-key)",
				id = "which_key_local",
			},
		},
	},
	{
		"https://codeberg.org/andyg/leap.nvim",
		lazy = false,
		init = function()
			vim.keymap.set({ "n", "x", "o" }, "s", "<Plug>(leap)")
			vim.keymap.set({ "n" }, "S", "<Plug>(leap-from-window)")
		end,
	},
	{
		"github/copilot.vim",
		lazy = false,
		cmd = "Copilot",
		init = function()
			-- by default, disable copilot for all filetypes:
			vim.g.copilot_filetypes = { ["*"] = false }
			vim.g.copilot_no_tab_map = true
			vim.keymap.set("i", "<c-l>", 'copilot#Accept("\\<CR>")', {
				expr = true,
				replace_keycodes = false,
				desc = "Copilot: Accept with newline",
			})
			vim.keymap.set("i", "<c-h>", "<Plug>(copilot-dismiss)", { desc = "Copilot: Dismiss" })
			vim.keymap.set("i", "<c-p>", "<Plug>(copilot-previous)", { desc = "Copilot: Previous" })
			vim.keymap.set("i", "<c-n>", "<Plug>(copilot-next)", { desc = "Copilot: Next" })
		end,
		keys = {
			-- only enable it explicitly per buffer:
			{ "<leader>ta", gh_buf_toggle, id = "toggle_ai", desc = "Toggle GenAI" },
			{ "<leader>tA", gh_global_disable, id = "disable_ai1", desc = "Disable GenAI" },
			{ "<leader>Ta", gh_global_disable, id = "disable_ai2", desc = "Disable GenAI" },
			{ "<leader>TA", gh_global_disable, id = "disable_ai3", desc = "Disable GenAI" },
		},
	},
	{
		"olimorris/codecompanion.nvim",
		version = "^20.0.0",
		cmd = {
			"CodeCompanion",
			"CodeCompanionActions",
			"CodeCompanionChat",
			"CodeCompanionCmd",
		},
		keys = {
			{ "<leader>aa", "<cmd>CodeCompanionChat Toggle<cr>", id = "ai_chat" },
			{ "<leader>aA", "<cmd>CodeCompanionActions<cr>", id = "ai_actions" },
			{ "<leader>Aa", "<cmd>CodeCompanionActions<cr>", id = "ai_actions" },
			{ "<leader>AA", "<cmd>CodeCompanionActions<cr>", id = "ai_actions" },
			{
				"<leader>ai",
				":CodeCompanion<space>",
				id = "ai_inline_simple",
				mode = { "n", "v" },
			},
			{
				"<leader>aI",
				":CodeCompanion<space>#{chat}<space>",
				id = "ai_inline_advanced1",
				mode = { "n", "v" },
			},
			{
				"<leader>Ai",
				":CodeCompanion<space>#{chat}<space>",
				id = "ai_inline_advanced2",
				mode = { "n", "v" },
			},
			{
				"<leader>AI",
				":CodeCompanion<space>#{chat}<space>",
				id = "ai_inline_advanced3",
				mode = { "n", "v" },
			},
			{ "<leader>ac", ":CodeCompanionCmd<space>", id = "ai_cmd" },
		},
		dependencies = {
			"cairijun/codecompanion-run-bash.nvim", -- sandboxed alternative to @run_command
			"franco-ruggeri/codecompanion-spinner.nvim",
			"nvim-lua/plenary.nvim",
			"nvim-treesitter/nvim-treesitter",
			"ravitemer/codecompanion-history.nvim", -- session management
		},
		init = function()
			vim.g.codecompanion_nvim_use_memory = false
			vim.g.codecompanion_nvim_open_in_curr_win = false
		end,
		config = function()
			require("codecompanion").setup({
				display = {
					chat = {
						icons = {
							chat_context = "📎️ ",
							chat_fold = "📦 ",
							sync_all = "⚡ ",
							sync_diff = "♻️ ",
							tool_failure = "❌ ",
							tool_in_progress = "⌛ ",
							tool_pending = "⏳  ",
							tool_success = "✅ ",
						},
						-- [!TIP] set `g:codecompanion_nvim_open_in_curr_buf` to `true`
						-- to open CodeCompanion Chat window in the current window:
						window = (vim.g.codecompanion_nvim_open_in_curr_win and { layout = "buffer" } or {}),
					},
				},
				diff_view = {
					layout = "inline",
					context_lines = 3,
					show_line_numbers = true,
					highlight_added = "DiffAdd",
					highlight_removed = "DiffDelete",
				},
				interactions = {
					shared = {
						keymaps = {
							always_accept = { modes = { n = "gdA" } },
							accept_change = { modes = { n = "gda" } },
							reject_change = { modes = { n = "gdr" } },
							cancel = { modes = { n = "gdc" } },
						},
					},
					chat = {
						keymaps = {
							_btw = { modes = { n = "gi" } },
							clear = { modes = { n = "gxx" } },
							clear_approvals = { modes = { n = "gxt" } },
							codeblock = false,
							copilot_stats = { modes = { n = "gs" } },
							fold_code = { modes = { n = "zM" } },
							goto_file_under_cursor = { modes = { n = "gf" } },
							options = { modes = { n = "g?" } },
							regenerate = { modes = { n = "gR" } },
							rules = { modes = { n = "gxr" } },
							system_prompt = { modes = { n = "gp" } },
							yank_code = false,
							yolo_mode = { modes = { n = "gm" } }, -- "mode"
						},
						adapter = {
							name = "copilot",
							model = "gpt-6-luna", -- good default to not run an easy prompt on an expensive model
						},
						slash_commands = {
							caveman = caveman_slash_command,
						},
						tools = {
							opts = {
								approval_mode = "auto",
							},
							run_bash = { opts = { judge = true } },
							run_command = { opts = { judge = true } },
							groups = {
								bash = {
									description = "Running bash scripts in sandboxed mode",
									system_prompt = "You can run bash scripts in sandboxed mode.",
									tools = { "run_bash" },
								},
								develop = {
									description = "Custom comprehensive skillset for development",
									system_prompt = "You have access to the following tools:"
										.. " interrupting to ask clarifying questions to the user;"
										.. " reading, searching and grepping through local files;"
										.. " getting git changes and diagnostics for given local files;"
										.. " deleting, writing and creating files in the working directory;"
										.. (vim.g.codecompanion_nvim_use_memory and " saving and retrieving conversation memory;" or "")
										.. " and searching the web and fetching webpages.",
									tools = {
										"ask_questions",
										"create_file",
										"delete_file",
										"edit_file",
										"fetch_webpage",
										"file_search",
										"files",
										"get_changed_files",
										"get_diagnostics",
										"grep_search",
										"read_file",
										"search_help",
										"web_search",
										vim.g.codecompanion_nvim_use_memory and "memory" or nil,
									},
									opts = {
										collapse_tools = false, -- show tools separately
									},
								},
								research = {
									description = "Custom comprehensive skillset for research",
									system_prompt = "You have access to the following tools:"
										.. " interrupting to ask clarifying questions to the user;"
										.. " reading, searching and grepping through local files;"
										.. " getting git changes and diagnostics for given local files;"
										.. (vim.g.codecompanion_nvim_use_memory and " saving and retrieving conversation memory;" or "")
										.. " and searching the web and fetching webpages.",
									tools = {
										"ask_questions",
										"fetch_webpage",
										"file_search",
										"get_changed_files",
										"get_diagnostics",
										"grep_search",
										"read_file",
										"search_help",
										"web_search",
										vim.g.codecompanion_nvim_use_memory and "memory" or nil,
									},
									opts = {
										collapse_tools = false, -- show tools separately
									},
								},
							},
						},
					},
					inline = {
						adapter = {
							name = "copilot",
							model = "gpt-6-luna", -- suprisingly cheap
						},
					},
					cmd = {
						adapter = {
							name = "copilot",
							model = "gpt-6-luna", -- suprisingly cheap
						},
					},
					background = {
						gates = {
							judge = {
								adapter = {
									name = "copilot",
									model = "gpt-6-luna", -- suprisingly cheap
								},
							},
						},
					},
				},
				opts = {
					log_level = vim.log.levels.WARN,
				},
				prompt_library = {
					markdown = {
						dirs = {
							vim.fn.expand("~/.config/codecompanion/prompts"),
						},
					},
				},
				rules = {
					opts = {
						chat = {
							autoload = {"default", "user"},
						},
					},
					user = {
						description = "User general GitHub Copilot rules",
						files = {
							"~/.config/copilot/copilot-instructions.md",
							"~/.config/copilot/instructions/*.instructions.md",
						},
					},
				},
				skills = {
					dirs = { -- NOTE: dir later in list takes precedence when skills clash
						--[[1250]] "~/.claude/skills", -- Global, Claude-Code-specific skills
						--[[2500]] "~/.agents/skills", -- Global, package-manager-installed skills
						--[[3750]] "$COPILOT_HOME/skills", -- Global, personal, GitHub-Copilot-specific skills
						--[[5000]] "~/.config/codecompanion/skills", -- Global, CodeCompanion-specific skills
						--[[6250]] ".claude/skills", -- Project-local, Claude-Code-specific project skills
						--[[7500]] ".github/skills", -- Project-local, GitHub-Copilot-specific skills
						--[[8750]] ".codecompanion/skills", -- Project-local, CodeCompanion-specific skills
					},
				},
				extensions = {
					run_bash = {
						enabled = true,
						opts = {
							sandbox = {
								backend = "sandlock", -- NOTE: ensure to have `sandlock` utility installed
								backends = {
									sandlock = {
										profile = vim.fs.joinpath(
											vim.env.XDG_CONFIG_HOME or vim.fn.expand("~/.config"),
											"sandlock",
											"codecompanion-run-bash-profile.toml"
										),
									},
								},
							},
						},
					},
					spinner = {},
					history = {
						enabled = true,
						opts = {
							keymap = "ghh",
							save_chat_keymap = "gcc",
							picker = "fzf-lua",
							picker_keymaps = {
								rename = { i = "<c-r>" },
								delete = { i = "<c-d>" },
								duplicate = { i = "<c-y>" },
							},
							continue_last_chat = false,
							delete_on_clearing_chat = true,
							dir_to_save = vim.fn.stdpath("data") .. "/codecompanion-history",
							enable_logging = true,
							summary = {
								create_summary = "gcs",
								browse_summaries_keymap = "ghs",
								generation_opts = {
									adapter = "copilot",
									model = "gpt-6-luna",
									context_size = 272000, -- max tokens the model supports
									include_references = true, -- slash command content
									include_tool_outputs = true,
									system_prompt = nil, -- string or function
									format_summary = nil, -- function to format generated summary
								},
							},
							title_generation_opts = {
								-- use lightweight model to avoid exhausting premium interactions:
								adapter = "copilot",
								model = "gpt-6-luna", -- suprisingly cheap
								-- refresh before and after the first prompt so that user prompt is considered:
								refresh_every_n_prompts = 1,
								max_refreshes = 2,
							},
						},
					},
				},
			})
		end,
	},
	{
		"polirritmico/monokai-nightasty.nvim",
		config = function()
			require("monokai-nightasty").setup({})
			require("monokai-nightasty").load()
			--
			local function isnonblank(x)
				if not x then return false end
				if type(x) == "number" then x = tostring(x) end
				if type(x) ~= "string" then return false end
				return not not string.find(x, "%S")
			end
			-- In tmux not set to xterm-256color, color behaves weirdly, so set some colors explicitly:
			if isnonblank(vim.env.TMUX) and vim.env.TERM ~= "xterm-256color" then
				vim.api.nvim_set_hl(0, "ColorColumn", { bg = "#2a2a2a" })
			end
		end,
	},
}
