return {
	"0xKitsune/pr.nvim",
	-- or use a local path:
	-- dir = "~/path/to/pr.nvim",
	dependencies = {
		"nvim-telescope/telescope.nvim", -- optional
	},
	config = function()
		require("pr").setup()
		-- pr.nvim assumes splitright when opening the HEAD pane; force it so BASE is left and HEAD is right
		local review = require("pr.review")
		for _, name in ipairs({ "show_side_by_side", "render_full_file_diff" }) do
			local orig = review[name]
			review[name] = function(...)
				local prev = vim.o.splitright
				vim.o.splitright = true
				local ok, err = pcall(orig, ...)
				vim.o.splitright = prev
				if not ok then error(err, 0) end
			end
		end
	end,
}
