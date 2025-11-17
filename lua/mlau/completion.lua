-- My Lovely Autocomplete (mlau) - Completion Module
-- Handles LSP completion requests and item formatting

local icons = require('mlau.icons')
local docs = require('mlau.docs')

local M = {}

-- State tracking
M.state = {
	active = false,
	last_request_id = nil,
	debounce_timer = nil,
}

-- Default config
M.config = {
	debounce_delay = 100,
	max_items = 50,
	trigger_characters = { '.', ':', '(' },
	show_kind_name = false,
	min_chars = 2,  -- Minimum characters before showing completions
	fuzzy_matching = false,  -- Use prefix-only by default (more predictable)
	debug = false,  -- Disable debug logging
}

-- Configure the completion module
function M.setup(config)
	M.config = vim.tbl_deep_extend('force', M.config, config or {})
end

-- Calculate the start column for completion
local function get_completion_start_col()
	local line = vim.api.nvim_get_current_line()
	local col = vim.api.nvim_win_get_cursor(0)[2]

	-- Walk backwards to find word start
	local start_col = col
	while start_col > 0 do
		local char = line:sub(start_col, start_col)
		if not char:match('[%w_]') then
			break
		end
		start_col = start_col - 1
	end

	return start_col + 1  -- Convert to 1-indexed
end

-- Get the current typed word prefix
local function get_typed_prefix()
	local line = vim.api.nvim_get_current_line()
	local col = vim.api.nvim_win_get_cursor(0)[2]

	-- Extract word from start to cursor
	local start_col = col
	while start_col > 0 do
		local char = line:sub(start_col, start_col)
		if not char:match('[%w_]') then
			break
		end
		start_col = start_col - 1
	end

	return line:sub(start_col + 1, col)
end

-- Fuzzy match function with strict gap limits
local function fuzzy_match(str, pattern)
	if pattern == '' then
		return true
	end

	str = str:lower()
	pattern = pattern:lower()

	-- Simple prefix match first (fast path)
	if str:sub(1, #pattern) == pattern then
		return true
	end

	-- Fuzzy match with gap limits: characters must appear in order with max gap of 1
	local pattern_idx = 1
	local pattern_len = #pattern
	local last_match_pos = 0
	local max_gap = 1  -- Maximum gap between consecutive matches

	for i = 1, #str do
		if pattern_idx > pattern_len then
			return true
		end

		if str:sub(i, i) == pattern:sub(pattern_idx, pattern_idx) then
			-- Check if gap is too large
			if last_match_pos > 0 and (i - last_match_pos - 1) > max_gap then
				return false  -- Gap too large, reject this match
			end
			last_match_pos = i
			pattern_idx = pattern_idx + 1
		end
	end

	return pattern_idx > pattern_len
end

-- Simple prefix match (stricter alternative)
local function prefix_match(str, pattern)
	if pattern == '' then
		return true
	end

	str = str:lower()
	pattern = pattern:lower()

	return str:sub(1, #pattern) == pattern
end

-- Filter completion items based on typed prefix
local function filter_items(items, prefix)
	-- Don't filter if prefix is too short
	if prefix == '' or #prefix < M.config.min_chars then
		-- But don't show everything - return empty if below min_chars
		if #prefix < M.config.min_chars then
			return {}
		end
		return items
	end

	local filtered = {}
	for _, item in ipairs(items) do
		local label = item.label or ''
		local word = item.insertText or label

		-- Check if item matches the prefix
		local matches = false
		if M.config.fuzzy_matching then
			-- Try prefix first, then fuzzy with strict gaps
			matches = prefix_match(label, prefix) or prefix_match(word, prefix) or
			         fuzzy_match(label, prefix) or fuzzy_match(word, prefix)
		else
			-- Strict prefix matching only
			matches = prefix_match(label, prefix) or prefix_match(word, prefix)
		end

		if matches then
			table.insert(filtered, item)
		end
	end

	return filtered
end

-- Extract function parameters from detail or label
local function extract_parameters(lsp_item)
	local detail = lsp_item.detail or ''
	local label = lsp_item.label or ''

	-- Try multiple extraction methods

	-- Method 1: Extract from detail field (common format)
	-- Formats: "(param: type): ReturnType" or "function name(param: type)" or "(param: type) => ReturnType"
	local params = detail:match('%((.-)%)') or detail:match('^%((.-)%)')

	-- Method 2: Try label field
	if not params or params == '' then
		params = label:match('%((.-)%)')
	end

	-- Method 3: Check if label already includes params (e.g., "getUserById(id: number)")
	if not params or params == '' then
		-- If label contains parens, extract content
		if label:find('%(') then
			params = label:match('%((.-)%)')
		end
	end

	-- Method 4: Try labelDetails if available (LSP 3.17+)
	if (not params or params == '') and lsp_item.labelDetails then
		if lsp_item.labelDetails.detail then
			params = lsp_item.labelDetails.detail:match('%((.-)%)')
		end
	end

	return params
end

-- Build info field for popup preview
local function build_info(lsp_item)
	local lines = {}

	-- Add full signature (label + detail)
	local signature = lsp_item.label or ''
	if lsp_item.detail and lsp_item.detail ~= '' then
		-- Check if detail is just the return type or full signature
		local detail = lsp_item.detail
		if not detail:match('^%s*%(') then
			-- Detail doesn't start with '(', so it's probably additional info
			signature = signature .. ' ' .. detail
		else
			-- Detail starts with '(', it's the full signature
			signature = signature .. detail
		end
	end
	table.insert(lines, signature)

	-- Add separator if we have documentation
	if lsp_item.documentation then
		table.insert(lines, '')
		table.insert(lines, '---')
		table.insert(lines, '')

		-- Add documentation
		local doc = lsp_item.documentation
		if type(doc) == 'table' then
			-- MarkupContent format
			if doc.value then
				for _, line in ipairs(vim.split(doc.value, '\n')) do
					table.insert(lines, line)
				end
			end
		elseif type(doc) == 'string' then
			for _, line in ipairs(vim.split(doc, '\n')) do
				table.insert(lines, line)
			end
		end
	end

	return table.concat(lines, '\n')
end

-- Convert LSP CompletionItem to vim completion item
local function lsp_item_to_vim_item(lsp_item)
	local icon = icons.get_icon(lsp_item.kind)
	local kind_name = M.config.show_kind_name and icons.get_kind_name(lsp_item.kind) or ''

	-- DEBUG: Log first few items to see LSP data
	if M.config.debug and (lsp_item.kind == 2 or lsp_item.kind == 3) then  -- Methods and Functions
		local log_path = vim.fn.expand('~/mlau_debug.log')
		local log_file = io.open(log_path, 'a')
		if log_file then
			log_file:write('=== LSP Item ===\n')
			log_file:write('label: ' .. (lsp_item.label or 'nil') .. '\n')
			log_file:write('detail: ' .. (lsp_item.detail or 'nil') .. '\n')
			log_file:write('kind: ' .. tostring(lsp_item.kind or 'nil') .. '\n')
			log_file:write('insertText: ' .. (lsp_item.insertText or 'nil') .. '\n')
			if lsp_item.labelDetails then
				log_file:write('labelDetails.detail: ' .. (lsp_item.labelDetails.detail or 'nil') .. '\n')
				log_file:write('labelDetails.description: ' .. (lsp_item.labelDetails.description or 'nil') .. '\n')
			end
			log_file:write('extracted params: ' .. (extract_parameters(lsp_item) or 'NONE') .. '\n')
			log_file:write('\n')
			log_file:close()
		end
	end

	-- Build the abbreviated display text with parameters for functions/methods
	local abbr = icon .. ' ' .. lsp_item.label
	local params = extract_parameters(lsp_item)

	-- For functions/methods/constructors, show parameters inline
	local is_callable = lsp_item.kind == 2 or   -- Method
	                    lsp_item.kind == 3 or   -- Function
	                    lsp_item.kind == 4      -- Constructor

	if is_callable and params then
		-- Add parameters to abbr (truncate if too long)
		local param_display = '(' .. params .. ')'
		if #param_display > 40 then
			param_display = param_display:sub(1, 37) .. '...'
		end
		abbr = icon .. ' ' .. lsp_item.label .. param_display
	end

	-- Menu shows kind name
	local menu = ''
	if kind_name ~= '' then
		menu = kind_name
	end

	-- Build info field for popup preview
	local info = build_info(lsp_item)

	-- Build vim completion item
	local item = {
		word = lsp_item.insertText or lsp_item.label,
		abbr = abbr,
		menu = menu,
		info = info,
		kind = kind_name,
		icase = 1,
		dup = 0,
		empty = 0,
		user_data = {
			lsp_item = lsp_item,  -- Store original for documentation
		},
	}

	return item
end

-- Handle LSP completion response
local function handle_lsp_response(err, result, ctx)
	if err or not result then
		M.state.active = false
		return
	end

	-- Check if this is an outdated response
	if M.state.last_request_id ~= ctx.bufnr then
		return
	end

	-- Parse result (can be CompletionList or CompletionItem[])
	local items = result.items or result
	if not items or #items == 0 then
		M.state.active = false
		return
	end

	-- Get the typed prefix for filtering
	local prefix = get_typed_prefix()

	-- Filter items based on what's been typed
	local filtered_items = filter_items(items, prefix)

	-- Convert to vim completion items
	local vim_items = {}
	for i, lsp_item in ipairs(filtered_items) do
		if i > M.config.max_items then
			break
		end
		table.insert(vim_items, lsp_item_to_vim_item(lsp_item))
	end

	if #vim_items == 0 then
		M.state.active = false
		return
	end

	-- Get the completion start column
	local start_col = get_completion_start_col()

	-- Trigger native vim completion
	vim.fn.complete(start_col, vim_items)
	M.state.active = true
end

-- Request LSP completion
function M.request_completion()
	local bufnr = vim.api.nvim_get_current_buf()

	-- Check if LSP is attached
	local clients = vim.lsp.get_clients({ bufnr = bufnr })
	if #clients == 0 then
		return
	end

	-- Get the first client's offset encoding
	local client = clients[1]
	local offset_encoding = client.offset_encoding or 'utf-16'

	-- Make position params with proper encoding
	local win = vim.api.nvim_get_current_win()
	local params = vim.lsp.util.make_position_params(win, offset_encoding)

	-- Track request to ignore outdated responses
	M.state.last_request_id = bufnr

	-- Send LSP completion request
	vim.lsp.buf_request(bufnr, 'textDocument/completion', params, handle_lsp_response)
end

-- Trigger completion with debouncing
function M.trigger_completion()
	-- Cancel existing timer
	if M.state.debounce_timer then
		vim.loop.timer_stop(M.state.debounce_timer)
		M.state.debounce_timer = nil
	end

	-- Create new debounce timer
	M.state.debounce_timer = vim.loop.new_timer()
	M.state.debounce_timer:start(M.config.debounce_delay, 0, vim.schedule_wrap(function()
		M.request_completion()
		M.state.debounce_timer = nil
	end))
end

-- Check if character should trigger completion
function M.should_trigger(char)
	if not char or char == '' then
		return false
	end

	-- Check if it's a trigger character
	for _, trigger_char in ipairs(M.config.trigger_characters) do
		if char == trigger_char then
			return true
		end
	end

	-- Check if it's alphanumeric (for auto-completion)
	return char:match('[%w_]') ~= nil
end

-- Cancel active completion
function M.cancel()
	if M.state.debounce_timer then
		vim.loop.timer_stop(M.state.debounce_timer)
		M.state.debounce_timer = nil
	end
	M.state.active = false
	docs.close()
end

-- Handle completion done
function M.on_completion_done()
	M.state.active = false

	-- Get the completed item
	local completed_item = vim.v.completed_item
	if not completed_item or not completed_item.user_data then
		docs.close()
		return
	end

	-- Close docs after a delay
	vim.defer_fn(function()
		docs.close()
	end, 500)
end

-- Show documentation for selected item
function M.show_docs_for_selected()
	if vim.fn.pumvisible() == 0 then
		return
	end

	local completed_item = vim.fn.complete_info({'selected'}).selected
	if completed_item < 0 then
		return
	end

	-- Get the completion menu info
	local items = vim.fn.complete_info({'items'}).items
	if not items or #items == 0 or not items[completed_item + 1] then
		return
	end

	local item = items[completed_item + 1]
	if not item.user_data or not item.user_data.lsp_item then
		return
	end

	local lsp_item = item.user_data.lsp_item
	docs.show(lsp_item)
end

return M
