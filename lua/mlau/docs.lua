-- My Lovely Autocomplete (mlau) - Documentation Module
-- Displays documentation preview in a floating window

local M = {}

-- State
M.state = {
	win = nil,
	buf = nil,
}

-- Config
M.config = {
	enabled = true,
	max_width = 60,
	max_height = 20,
	border = 'rounded',
}

-- Configure the docs module
function M.setup(config)
	M.config = vim.tbl_deep_extend('force', M.config, config or {})
end

-- Close the documentation window
function M.close()
	if M.state.win and vim.api.nvim_win_is_valid(M.state.win) then
		vim.api.nvim_win_close(M.state.win, true)
		M.state.win = nil
	end
	if M.state.buf and vim.api.nvim_buf_is_valid(M.state.buf) then
		vim.api.nvim_buf_delete(M.state.buf, { force = true })
		M.state.buf = nil
	end
end

-- Parse markdown content (simple version)
local function parse_markdown(text)
	if type(text) == 'table' then
		-- MarkupContent format
		if text.kind == 'markdown' then
			return vim.split(text.value, '\n')
		elseif text.kind == 'plaintext' then
			return vim.split(text.value, '\n')
		end
	elseif type(text) == 'string' then
		return vim.split(text, '\n')
	end
	return {}
end

-- Calculate window dimensions
local function get_window_config(lines)
	local width = 0
	for _, line in ipairs(lines) do
		width = math.max(width, #line)
	end
	width = math.min(width, M.config.max_width)
	width = math.max(width, 20)  -- Minimum width

	local height = math.min(#lines, M.config.max_height)
	height = math.max(height, 1)  -- Minimum height

	-- Get cursor position
	local cursor_pos = vim.api.nvim_win_get_cursor(0)
	local cursor_row = cursor_pos[1]
	local cursor_col = cursor_pos[2]

	-- Calculate window position (to the right of cursor)
	local win_width = vim.api.nvim_win_get_width(0)
	local win_height = vim.api.nvim_win_get_height(0)

	-- Try to place to the right, fall back to left if not enough space
	local col = cursor_col + 2
	if col + width + 4 > win_width then
		col = math.max(0, cursor_col - width - 4)
	end

	-- Try to place below cursor, fall back to above if not enough space
	local row = 1
	if cursor_row + height + 2 > win_height then
		row = -(height + 1)
	end

	return {
		relative = 'cursor',
		width = width,
		height = height,
		row = row,
		col = col,
		anchor = 'NW',
		style = 'minimal',
		border = M.config.border,
	}
end

-- Show documentation for an LSP completion item
function M.show(lsp_item)
	if not M.config.enabled then
		return
	end

	-- Close existing window
	M.close()

	-- Extract documentation
	local doc = lsp_item.documentation
	if not doc or doc == '' then
		return
	end

	-- Parse documentation content
	local lines = parse_markdown(doc)
	if #lines == 0 then
		return
	end

	-- Create buffer
	M.state.buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(M.state.buf, 0, -1, false, lines)
	vim.api.nvim_buf_set_option(M.state.buf, 'modifiable', false)
	vim.api.nvim_buf_set_option(M.state.buf, 'bufhidden', 'wipe')

	-- Create window
	local win_config = get_window_config(lines)
	M.state.win = vim.api.nvim_open_win(M.state.buf, false, win_config)

	-- Set window options
	vim.api.nvim_win_set_option(M.state.win, 'wrap', true)
	vim.api.nvim_win_set_option(M.state.win, 'linebreak', true)

	-- Auto-close on cursor move or mode change
	vim.api.nvim_create_autocmd({ 'CursorMovedI', 'InsertLeave' }, {
		buffer = vim.api.nvim_get_current_buf(),
		callback = function()
			-- Only close if completion menu is not visible
			if vim.fn.pumvisible() == 0 then
				M.close()
				return true  -- Delete autocmd
			end
		end,
		once = false,
	})
end

return M
