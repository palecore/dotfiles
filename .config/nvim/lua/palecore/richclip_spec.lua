describe("richclip.extract_selection", function()
	local richclip = require("palecore.richclip")
	local buf

	before_each(function()
		buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "alpha one", "beta two", "gamma three", "delta" })
	end)

	after_each(function() vim.api.nvim_buf_delete(buf, { force = true }) end)

	local function pos(row, col) return { buf, row, col, 0 } end

	it("takes whole lines in linewise mode from mid-line positions", function()
		assert.equals("beta two\ngamma three", richclip.extract_selection(buf, "V", pos(2, 4), pos(3, 3)))
	end)

	it("takes whole lines in linewise mode for a single line", function()
		assert.equals("beta two", richclip.extract_selection(buf, "V", pos(2, 5), pos(2, 2)))
	end)

	it("takes whole first and last lines when linewise selection is reversed", function()
		assert.equals("beta two\ngamma three", richclip.extract_selection(buf, "V", pos(3, 3), pos(2, 4)))
	end)

	it("takes exact range in charwise mode", function()
		assert.equals("a two\ngamm", richclip.extract_selection(buf, "v", pos(2, 4), pos(3, 4)))
	end)

	it("takes exact range in reversed charwise mode", function()
		assert.equals("a two\ngamm", richclip.extract_selection(buf, "v", pos(3, 4), pos(2, 4)))
	end)
end)

describe("richclip.extract_selection blockwise", function()
	local richclip = require("palecore.richclip")
	local block = "\22"
	local buf

	before_each(function()
		buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
			"- Drop articles (a/an/the).",
			"- Drop filler (just/really).",
			"- Drop hedging.",
		})
	end)

	after_each(function() vim.api.nvim_buf_delete(buf, { force = true }) end)

	local function pos(row, col) return { buf, row, col, 0 } end

	local expected_to_eol = "Drop articles (a/an/the).\nDrop filler (just/really).\nDrop hedging."

	it("skips the indentation prefix on every line when extended to line end", function()
		local text = richclip.extract_selection(buf, block, pos(1, 3), pos(3, 15), { to_eol = true })
		assert.equals(expected_to_eol, text)
	end)

	it("skips the indentation prefix when the to-line-end selection is reversed", function()
		local text = richclip.extract_selection(buf, block, pos(3, 15), pos(1, 3), { to_eol = true })
		assert.equals(expected_to_eol, text)
	end)

	it("takes a fixed column span without to_eol", function()
		assert.equals("Drop\nDrop\nDrop", richclip.extract_selection(buf, block, pos(1, 3), pos(3, 6)))
	end)

	it("handles lines shorter than the block", function()
		vim.api.nvim_buf_set_lines(buf, 2, 3, false, { "- D" })
		assert.equals("Drop\nDrop\nD", richclip.extract_selection(buf, block, pos(1, 3), pos(3, 6)))
	end)
end)
