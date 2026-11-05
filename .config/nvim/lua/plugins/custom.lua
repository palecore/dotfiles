---My custom neovim configuration.

local function codecompanion_model_def()
	return {
		function()
			local _, codecompanion = pcall(require, "codecompanion")
			if not codecompanion then return "" end
			--
			local chat_info = codecompanion.last_chat()
			if not chat_info then return "" end
			--
			local curr_bufnr = vim.api.nvim_get_current_buf()
			local chat_bufnr = chat_info.bufnr
			if not chat_bufnr or chat_bufnr ~= curr_bufnr then return "" end
			--
			local model_name = (((chat_info or {}).adapter or {}).model or {}).name or ""
			return model_name
		end,
		color = { fg = "#272822", bg = "#66d9ef" },
	}
end

local function shred_nonempty_file()
	local filepath = vim.api.nvim_buf_get_name(0)
	if filepath == "" then
		vim.notify("Not a file buffer", vim.log.levels.WARN)
		return
	end
	-- ensure it's a real file in the file system:
	if vim.fn.filereadable(filepath) ~= 1 then
		vim.notify("Not a readable file: " .. filepath, vim.log.levels.WARN)
		return
	end
	if vim.fn.confirm("Shred this file?\n" .. filepath, "&Yes\n&No", 2) == 1 then
		vim.api.nvim_buf_delete(0, { force = true })
		vim.fn.jobstart({ "shred", "-zu", filepath }, {
			on_exit = function(_, code)
				if code ~= 0 then vim.notify("Shred failed for " .. filepath, vim.log.levels.ERROR) end
			end,
		})
	end
end

local function delete_nonempty_file()
	if vim.fn.confirm("Delete this non-empty file?", "&Yes\n&No", 2) == 1 then vim.cmd("Delete!") end
end

---@type LazySpec[]
return {
	{ "gpanders/editorconfig.nvim" },
	{ "tpope/vim-eunuch" },
	{ "tpope/vim-repeat" },
	{ "tpope/vim-speeddating" },
	{ "tpope/vim-surround" },
	{
		"tpope/vim-dispatch",
		keys = {
			{ "<leader>dd", "<cmd>Delete<cr>", id = "delete_this" },
			{ "<leader>dD", delete_nonempty_file, id = "delete_this_force_dD" },
			{ "<leader>Dd", delete_nonempty_file, id = "delete_this_force_Dd" },
			{ "<leader>DD", delete_nonempty_file, id = "delete_this_force_DD" },
			{ "<leader>dS", shred_nonempty_file, id = "shred_this_force_dS" },
			{ "<leader>Ds", shred_nonempty_file, id = "shred_this_force_Ds" },
			{ "<leader>DS", shred_nonempty_file, id = "shred_this_force_DS" },
		},
	},
	{
		-- Convenient commenting out of text blocks
		"numToStr/Comment.nvim",
		opts = {},
	},
	{
		-- My custom colorscheme based on monokai
		"sickill/vim-monokai",
		enabled = false,
		config = function()
			vim.cmd.colorscheme("monokai")
			require("custom-helpers").on_lazy_done(function()
				vim.api.nvim_set_hl(0, "Identifier", { fg = "#7070F0" })
				vim.api.nvim_set_hl(0, "Operator", { fg = "#f8f8f2", bold = true })
				vim.api.nvim_set_hl(0, "Constant", { fg = "#ef5939" })
				vim.api.nvim_set_hl(0, "StorageClass", { fg = "#66d9ef" })
				vim.api.nvim_set_hl(0, "Special", { fg = "#f92672", bold = true })
				vim.api.nvim_set_hl(0, "Label", { fg = "#fd971f", bold = true })
			end)
		end,
	},
	-- Enhanced status line
	{
		"nvim-lualine/lualine.nvim",
		config = function()
			local custom_branch = {
				"branch",
				icon = "|-",
				fmt = function(str)
					if str:len() > 30 then return str:sub(1, 29) .. "…" end
					return str
				end,
			}
			local custom_diagnostics = {
				"diagnostics",
				symbols = { error = "E", warn = "W", info = "I", hint = "H" },
			}
			local custom_fileformat = {
				"fileformat",
				symbols = { unix = "\\n", dos = "\\r\\n", mac = "\\r" },
			}
			require("lualine").setup({
				options = {
					section_separators = { left = "", right = "" },
					component_separators = { left = "|", right = "|" },
					globalstatus = false,
				},
				sections = {
					lualine_b = { custom_branch, "diff", custom_diagnostics },
					lualine_x = {
						"encoding",
						codecompanion_model_def(),
						require("palecore.gh-copilot").buf_status_def(),
					},
					lualine_y = { custom_fileformat, "filetype" },
					lualine_z = { "progress", "location" },
				},
			})

			-- General, Miscellaneous Lightweight Settings
			-- -------------------------------------------
			-- NOTE: These are not lualine-related.

			-- helper functions

			local lazy_fn = require("custom-helpers").lazy_fn
			local nvim_cmd = require("custom-helpers").nvim_cmd

			-- General Options
			-- ---------------

			vim.o.compatible = false

			vim.o.number = true
			vim.o.relativenumber = true

			vim.o.ignorecase = true
			vim.o.smartcase = true
			vim.o.hlsearch = false

			vim.o.splitbelow = true
			vim.o.splitright = true

			-- Scroll offset of 3
			vim.o.scrolloff = 3
			vim.o.joinspaces = false

			vim.opt.completeopt = { "menu", "menuone", "noselect" }

			-- Default indentation - 4 spaces
			vim.o.tabstop = 4
			vim.o.shiftwidth = 4
			vim.o.expandtab = true

			-- Text Wrapping:
			-- Show whitespace characters:
			vim.o.list = true
			vim.opt.listchars = { extends = "»", precedes = "…", tab = "¦ ", trail = "…" }
			-- Other cool glyphs: ·…»¬→˲¦
			vim.o.wrap = false
			vim.opt_global.textwidth = 80
			vim.opt_global.colorcolumn = { "+1" }

			vim.o.breakat = " {([:,."
			vim.o.showbreak = "↳·"
			vim.o.linebreak = true
			vim.o.breakindent = true
			vim.o.breakindentopt = "list:-1"

			-- rely on syntax for folding by default:
			vim.o.foldmethod = "syntax"
			vim.o.foldlevel = 3

			vim.o.backup = false
			vim.o.backupdir = vim.fs.joinpath(vim.fn.stdpath("state"), "/backup")
			vim.opt.diffopt = {
				"vertical",
				"filler",
				"foldcolumn:1",
				"indent-heuristic",
				"algorithm:patience",
				"internal",
			}

			vim.o.clipboard = "unnamedplus"

			-- syntax highlighting:
			vim.o.termguicolors = true

			vim.g.monokai_term_italic = 1
			vim.g.monokai_gui_italic = 1
			vim.g.java_highlight_all = 1
			vim.g.java_highlight_functions = 1
			-- Shape of the cursor
			vim.opt.guicursor = table.concat({ "n-v-sm:block", "i-c-ci-ve:ver25", "r-cr-o:hor20" }, ",")
			-- netrw:
			vim.g.netrw_banner = 0
			vim.g.netrw_liststyle = 3
			vim.g.netrw_winsize = 32
			vim.g.netrw_localrmdiropt = "rf"
			--
			-- General Keybindings
			-- -------------------

			local action_store = require("custom-action-store")

			-- Define helper functions:
			local function diagno_next() vim.diagnostic.jump({ count = 0 + 1, float = true }) end
			local function cd_to_here()
				nvim_cmd({ "cd", "%:h" })
				print(nvim_cmd("pwd"))
			end
			local function paste_strfdate() return vim.fn.strftime("%Y-%m-%d") end
			local function paste_strftime() return vim.fn.strftime("%H:%M") end
			local function paste_curfile() return vim.fn.expand("%") end
			local function diagno_prev() vim.diagnostic.jump({ count = 0 - 1, float = true }) end
			local function diagno_list() vim.diagnostic.setloclist({}) end
			---Jump to the first item only if there is just only one item.
			---Otherwise, open quickfix list (but don't switch to it).
			---@param options vim.lsp.LocationOpts.OnList
			local function fill_qf_jump_only_if_first(options)
				vim.fn.setqflist(options.items, " ")
				if #options.items == 1 then
					vim.cmd.cfirst()
				else
					local cur_win = vim.api.nvim_get_current_win()
					vim.cmd.copen()
					vim.api.nvim_set_current_win(cur_win)
				end
			end
			local function go_to_definition()
				return vim.lsp.buf.definition({ reuse_win = true, on_list = fill_qf_jump_only_if_first })
			end
			action_store.set_action("goto_defs", go_to_definition)
			local function goto_defs_action() action_store.exec_action("goto_defs") end

			local function go_to_typedef()
				return vim.lsp.buf.definition({ reuse_win = true, on_list = fill_qf_jump_only_if_first })
			end
			action_store.set_action("goto_typedefs", go_to_typedef)
			local function goto_typedefs_action() action_store.exec_action("goto_typedefs") end

			local function go_to_references()
				return vim.lsp.buf.references(
					{ includeDeclaration = false },
					{ on_list = fill_qf_jump_only_if_first }
				)
			end
			action_store.set_action("goto_refs", go_to_references)
			local function goto_refs_action() action_store.exec_action("goto_refs") end

			local rename_symbol = vim.lsp.buf.rename
			local code_actions = vim.lsp.buf.code_action
			local function window_close() vim.api.nvim_buf_delete(0, { force = true }) end

			local function toggle_wrap()
				local new_wrap = not vim.opt_local.wrap:get()
				vim.opt_local.wrap = new_wrap
				if new_wrap then
					vim.opt_local.textwidth = 0
					vim.opt_local.colorcolumn = {}
				else
					vim.opt_local.textwidth = nil
					vim.opt_local.colorcolumn = nil
				end
				print(new_wrap and "wrap" or "nowrap")
			end

			---Execute a provided Vim command and capture its output to the clipboard.
			---@param opts vim.api.keyset.create_user_command.command_args
			local function capture_usercmd(opts)
				-- Normalize options:
				opts = opts or {}
				--
				local output = vim.fn.execute(opts.args)
				-- Remove leading newline that execute() often returns
				output = output:gsub("^%s+", "")
				-- Try to target the same register as the one used for yanking etc.:
				local target_register = ""
				local clipboard_reg = vim.api.nvim_get_option_value("clipboard", {})
				if clipboard_reg == "unnamed" then
					target_register = "*"
				elseif clipboard_reg == "unnamedplus" then
					target_register = "+"
				end
				vim.fn.setreg(target_register, output)
				local lines_count = #vim.split(output or "", "\r?\n", { trimempty = true })
				vim.notify(("%d lines captured to the clipboard."):format(lines_count), vim.log.levels.INFO)
			end
			vim.api.nvim_create_user_command("Capture", capture_usercmd, {
				complete = "command",
				desc = "Execute a Vim command and capture its output to the clipboard",
				force = true,
				nargs = "+",
			})

			---@return string text
			local function get_text_by_mode()
				local mode = vim.api.nvim_get_mode().mode
				local buf = 0

				-- VISUAL MODES: get selection
				if mode == "v" or mode == "V" or mode == "\22" then
					local start_pos = vim.fn.getpos("v")
					local end_pos = vim.fn.getpos(".")

					local start_row, start_col = start_pos[2] - 1, start_pos[3] - 1
					local end_row, end_col = end_pos[2] - 1, end_pos[3]

					local lines = vim.api.nvim_buf_get_text(buf, start_row, start_col, end_row, end_col, {})
					return table.concat(lines, "\n")
				end

				-- INSERT MODE: get current line
				if mode:match("[iR]") then return vim.api.nvim_get_current_line() end

				-- NORMAL (and everything else): get whole buffer
				local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
				return table.concat(lines, "\n")
			end

			local function yank_md_as_rich()
				local text = get_text_by_mode()
				local chars_count = #text
				local lines_count = #vim.split(text, "\r?\n", { trimempty = false })

				local tmp_html = vim.fn.fnamemodify(vim.fn.tempname(), ":t") .. ".html"
				vim.system(
					{ "pandoc", "--from=gfm", "--to=html", "-o", tmp_html },
					{ stdin = text },
					function(pandoc_out)
						if pandoc_out.code ~= 0 then
							local msg = "Pandoc failed to convert markdown to HTML: " .. (pandoc_out.stderr or "")
							vim.notify(msg, vim.log.levels.ERROR)
							return
						end

						vim.system({
							"powershell.exe",
							"-NoProfile",
							"-Command",
							"$path = $input | Out-String; $path = $path.Trim(); Get-Content $path | Set-Clipboard -AsHtml",
						}, { stdin = tmp_html }, function(ps_out)
							vim.schedule(function() vim.fn.delete(tmp_html) end)
							if ps_out.code ~= 0 then
								local msg = "Filling Windows clipboard with rich text failed: "
									.. (ps_out.stderr or "")
								vim.notify(msg, vim.log.levels.ERROR)
							else
								local msg = ("Rich text from %d chars / %d lines copied to clipboard."):format(
									chars_count,
									lines_count
								)
								vim.notify(msg, vim.log.levels.INFO)
							end
						end)
					end
				)
			end

			local function paste_rich_as_markdown()
				local self = {}
				function self:start() self:powershell_get_rich_clip_html() end
				function self:powershell_get_rich_clip_html()
					-- Both Get-Clipboard and .NET Clipboard decode CF_HTML (UTF-8) with the ANSI code
					-- page, causing mojibake. Read the raw bytes via Win32 and write them unchanged.
					local ps_script = [[
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class RawClip {
  [DllImport("user32.dll")] static extern bool OpenClipboard(IntPtr h);
  [DllImport("user32.dll")] static extern bool CloseClipboard();
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern uint RegisterClipboardFormat(string n);
  [DllImport("user32.dll")] static extern IntPtr GetClipboardData(uint f);
  [DllImport("kernel32.dll")] static extern IntPtr GlobalLock(IntPtr h);
  [DllImport("kernel32.dll")] static extern bool GlobalUnlock(IntPtr h);
  [DllImport("kernel32.dll")] static extern UIntPtr GlobalSize(IntPtr h);
  public static byte[] Get() {
    if (!OpenClipboard(IntPtr.Zero)) return null;
    try {
      IntPtr h = GetClipboardData(RegisterClipboardFormat("HTML Format"));
      if (h == IntPtr.Zero) return null;
      IntPtr p = GlobalLock(h);
      try {
        int n = (int)(ulong)GlobalSize(h);
        byte[] b = new byte[n];
        Marshal.Copy(p, b, 0, n);
        return b;
      } finally { GlobalUnlock(h); }
    } finally { CloseClipboard(); }
  }
}
'@
$b = [RawClip]::Get()
if ($b -eq $null) { [Console]::Error.WriteLine('No HTML on clipboard'); exit 1 }
$o = [Console]::OpenStandardOutput()
$o.Write($b, 0, $b.Length)
$o.Flush()
]]
					-- -EncodedCommand takes base64 of UTF-16LE (script is pure ASCII):
					local encoded = vim.base64.encode((ps_script:gsub("\r?\n", "\r\n"):gsub(".", "%0\0")))
					vim.system({
						"powershell.exe",
						"-NoProfile",
						"-NonInteractive",
						"-EncodedCommand",
						encoded,
					}, {}, function(ps_out)
						if ps_out.code ~= 0 then
							local msg = "Failed to get clipboard HTML: " .. (ps_out.stderr or "")
							vim.notify(msg, vim.log.levels.ERROR)
							return
						end
						local html_text = (ps_out.stdout or ""):gsub("%z+$", "")
						self:extract_html_body(html_text)
					end)
				end
				function self:extract_html_body(html_text)
					local body = html_text:match("<body[^>]*>(.-)</body>") or html_text
					body = self:clean_html(body)
					self:pandoc_from_html_to_gfm(body)
				end
				function self:clean_html(html_text)
					-- Clipboard HTML often wraps text in noisy span elements. Keep text, drop tags.
					html_text = html_text:gsub("<span[^>]*>", ""):gsub("</span>", "")

					-- Keep only href on links. Pandoc then converts these minimal HTML links
					-- to Markdown links, ignoring styling and clipboard-specific metadata.
					html_text = html_text:gsub("(<a%s+.-%s*>)(.-)(</a%s*>)", function(opening, text, closing)
						local href = opening:match("href%s*=%s*[\"']([^\"']-)[\"']")
						if not href then return text end
						return '<a href="' .. href .. '">' .. text .. closing
					end)

					return html_text
				end
				function self:pandoc_from_html_to_gfm(html_utf8_text)
					vim.system(
						{ "pandoc", "--from=html", "--to=gfm" },
						{ stdin = html_utf8_text, stdout = true },
						function(pandoc_out)
							if pandoc_out.code ~= 0 then
								local msg = "Pandoc failed to convert HTML to markdown: "
									.. (pandoc_out.stderr or "")
								vim.notify(msg, vim.log.levels.ERROR)
								return
							end
							self:put_text_to_buf(pandoc_out.stdout or "")
						end
					)
				end
				function self:put_text_to_buf(text)
					local lines = vim.split(text, "\r?\n", { trimempty = false })
					vim.schedule(function()
						vim.api.nvim_put(lines, "l", true, true)
						vim.notify(
							("Pasted %d lines of markdown from rich text."):format(#lines),
							vim.log.levels.INFO
						)
					end)
				end
				self:start()
			end

			local function run_this_file()
				local cur_file = vim.api.nvim_buf_get_name(0)
				local is_executable = vim.fn.executable(cur_file) == 1
				-- "executable file" case:
				if is_executable then
					nvim_cmd({ "split" })
					nvim_cmd({ "enew" })
					nvim_cmd({ "terminal", cur_file })
					return
				end
				-- "script buffer or file" case:
				local lines = vim.api.nvim_buf_get_lines(0, 0, -1, true)
				local has_shebang_line = vim.startswith(lines[1] or "", "#!")
				if has_shebang_line then
					local temp_file = vim.fn.tempname()
					vim.fn.writefile(lines, temp_file, "")
					vim.uv.fs_chmod(temp_file, tonumber("0700", 8), function() end)
					local function on_exit() vim.fn.delete(temp_file, "") end
					nvim_cmd({ "split" })
					nvim_cmd({ "enew" })
					vim.fn.jobstart({ temp_file }, { term = true, on_exit = on_exit })
					return
				end
			end
			--
			local function tell_error(msg) vim.notify(msg, vim.log.levels.ERROR) end
			local function run_this_nlua_file()
				local lines = vim.api.nvim_buf_get_lines(0, 0, -1, true)
				local chunk, err = loadstring(table.concat(lines, "\n"))
				if err then
					tell_error("Error loading Lua chunk:\n" .. err)
				elseif not chunk then
					tell_error("Unknown error loading Lua chunk!")
				else
					chunk()
				end
			end
			--
			action_store.set_action("run_this_file", run_this_file)
			action_store.set_action("run_this_file", run_this_nlua_file, { filetype = "lua" })
			--
			local function run_this_file_action() action_store.exec_action("run_this_file") end

			local function async_format_null_ls_prio()
				local fallback = function() vim.lsp.buf.format({ async = true }) end
				--
				local has_null_ls, null_ls_srcs = pcall(require, "null-ls.sources")
				if not has_null_ls then return fallback() end
				--
				local is_visual_mode = string.lower((vim.api.nvim_get_mode() or {}).mode) == "v"
				local fmt_method = is_visual_mode and "NULL_LS_RANGE_FORMATTING" or "NULL_LS_FORMATTING"
				--
				local ft = vim.bo.filetype
				local ft_has_null_ls = #null_ls_srcs.get_available(ft, fmt_method) > 0
				if not ft_has_null_ls then return fallback() end
				--
				local is_null_ls_client_attached = #vim.lsp.get_clients({ bufnr = 0, name = "null-ls" }) > 0
				if not is_null_ls_client_attached then return fallback() end
				--
				return vim.lsp.buf.format({ async = true, name = "null-ls" })
			end
			action_store.set_action("format", async_format_null_ls_prio)
			local function format_action() action_store.exec_action("format") end

			-- Define actual keybindings:

			-- Apply (C)ode (F)ormatting:
			vim.keymap.set({ "n", "v" }, "<leader>cf", format_action)
			-- Jump to next (D)iagnostic:
			vim.keymap.set("n", "]d", diagno_next)
			-- Jump to previous (D)iagnostic:
			vim.keymap.set("n", "[d", diagno_prev)
			-- Show (D)iagnostic list:
			vim.keymap.set("n", "<leader>qq", diagno_list)
			vim.keymap.set("n", "<leader>rn", rename_symbol)
			vim.keymap.set("n", "<leader>ca", code_actions)
			vim.keymap.set("n", "gd", goto_defs_action)
			vim.keymap.set("n", "gD", goto_typedefs_action)
			-- (G)o to (R)eferences:
			vim.keymap.set("n", "gr", goto_refs_action)
			-- Clear unnecessary default `gr...` keybindings
			-- (overwrite them first):
			vim.keymap.set("n", "gri", "")
			vim.keymap.del("n", "gri")
			vim.keymap.set("n", "gra", "")
			vim.keymap.del("n", "gra")
			vim.keymap.set("n", "grn", "")
			vim.keymap.del("n", "grn")
			vim.keymap.set("n", "grr", "")
			vim.keymap.del("n", "grr")
			-- Clear unnecessary default `gx` keymap
			vim.keymap.del("n", "gx")

			-- Prepare a (L)azy-(R)eload command to reload a plugin:
			vim.keymap.set("n", "<leader>lr<space>", ":Lazy<space>reload<space>")
			-- (C)hange (D)irectory to that of current file's:
			vim.keymap.set("n", "<leader>cd", cd_to_here)
			-- Open terminal, the e(X)ecution environment:
			vim.keymap.set("n", "<leader>x", lazy_fn(nvim_cmd, "terminal"))
			-- (R)-egister-like-paste default clipboard while in insert mode:
			vim.keymap.set("i", "<c-r><c-r>", "<c-r>+")
			-- (R)egister-like-paste current (D)ate
			-- (precision: days; standard: rfc-3339):
			vim.keymap.set("i", "<c-r><c-d>", paste_strfdate, { expr = true })
			-- (R)egister-like-paste current (T)ime
			-- (precision: minutes; standard: rfc-3339):
			vim.keymap.set("i", "<c-r><c-t>", paste_strftime, { expr = true })
			-- (R)egister-like-paste current name/path of the current (F)ile:
			vim.keymap.set("i", "<c-r><c-f>", paste_curfile, { expr = true, desc = "paste_curfile" })
			-- (G)it-(A)dd current file:
			vim.keymap.set("n", "<leader>ga", "<cmd>Git add %<cr>")
			--(W)indow: (C)lose it for good:
			vim.keymap.set("n", "<C-W>C", window_close)
			--(R)un this file:
			vim.keymap.set("n", "<leader>rR", run_this_file_action)
			vim.keymap.set("n", "<leader>Rr", run_this_file_action)
			vim.keymap.set("n", "<leader>RR", run_this_file_action)
			--(T)oggle (W)rapping option:
			vim.keymap.set("n", "<leader>tw", toggle_wrap)

			-- Go through the quickfix list without entering command mode:
			vim.keymap.set("n", "<leader>cn", "<cmd>cnext<cr>", { desc = "next quickfix item" })
			vim.keymap.set("n", "<leader>cN", "<cmd>clast<cr>", { desc = "last quickfix item" })
			vim.keymap.set("n", "<leader>CN", "<cmd>clast<cr>", { desc = "last quickfix item" })
			vim.keymap.set("n", "<leader>cp", "<cmd>cprevious<cr>", { desc = "previous quickfix item" })
			vim.keymap.set("n", "<leader>cP", "<cmd>cfirst<cr>", { desc = "first quickfix item" })
			vim.keymap.set("n", "<leader>CP", "<cmd>cfirst<cr>", { desc = "first quickfix item" })
			vim.keymap.set("n", "<leader>co", "<cmd>copen<cr>", { desc = "open quickfix itemlist" })
			vim.keymap.set("n", "<leader>cc", "<cmd>cclose<cr>", { desc = "close quickfix itemlist" })

			-- Rich text manipulation:
			vim.keymap.set(
				{ "n", "v" },
				"<leader>yy",
				yank_md_as_rich,
				{ desc = "yank markdown as rich text" }
			)
			vim.keymap.set(
				{ "n", "v" },
				"<leader>pp",
				paste_rich_as_html,
				{ desc = "paste rich text as markdown" }
			)
		end,
	},
}
