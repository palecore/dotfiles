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
