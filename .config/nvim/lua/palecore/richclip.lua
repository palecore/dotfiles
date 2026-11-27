local M = {}

---Extract selected text for the given visual mode.
---@param buf integer
---@param mode string "v", "V" or "\22" (blockwise)
---@param start_pos integer[] `getpos()`-style position of selection start
---@param end_pos integer[] `getpos()`-style position of selection end (cursor)
---@param opts? { to_eol?: boolean } `to_eol`: blockwise selection extended with `$`
---@return string text
function M.extract_selection(buf, mode, start_pos, end_pos, opts)
	-- Blockwise: the same column span from every selected line (byte columns):
	if mode == "\22" then
		local top, bottom = math.min(start_pos[2], end_pos[2]), math.max(start_pos[2], end_pos[2])
		local left, right = math.min(start_pos[3], end_pos[3]), math.max(start_pos[3], end_pos[3])
		local to_eol = opts and opts.to_eol
		local block = {}
		for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, top - 1, bottom, false)) do
			table.insert(block, line:sub(left, (not to_eol) and right or nil))
		end
		return table.concat(block, "\n")
	end

	-- Ensure the start position is before the end position:
	if start_pos[2] > end_pos[2] or (start_pos[2] == end_pos[2] and start_pos[3] > end_pos[3]) then
		start_pos, end_pos = end_pos, start_pos
	end

	-- Convert 1-based inclusive positions to 0-based, end-exclusive:
	local start_row, start_col = start_pos[2] - 1, start_pos[3] - 1
	local end_row, end_col = end_pos[2] - 1, end_pos[3]

	-- Linewise: whole lines from the first to the last selected one:
	if mode == "V" then
		return table.concat(vim.api.nvim_buf_get_lines(buf, start_row, end_row + 1, false), "\n")
	end

	local lines = vim.api.nvim_buf_get_text(buf, start_row, start_col, end_row, end_col, {})
	return table.concat(lines, "\n")
end

---@return string text
function M.get_text_by_mode()
	local mode = vim.api.nvim_get_mode().mode
	local buf = 0

	-- VISUAL MODES: get selection
	if mode == "v" or mode == "V" or mode == "\22" then
		local to_eol = vim.fn.winsaveview().curswant == vim.v.maxcol
		return M.extract_selection(
			buf,
			mode,
			vim.fn.getpos("v"),
			vim.fn.getpos("."),
			{ to_eol = to_eol }
		)
	end

	-- INSERT MODE: get current line
	if mode:match("[iR]") then return vim.api.nvim_get_current_line() end

	-- NORMAL (and everything else): get whole buffer
	local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
	return table.concat(lines, "\n")
end

---Convert markdown from the current selection/line/buffer to rich text (HTML)
---and put it onto the Windows clipboard.
function M.yank_md_as_rich()
	local text = M.get_text_by_mode()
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
					local msg = "Filling Windows clipboard with rich text failed: " .. (ps_out.stderr or "")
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

return M
