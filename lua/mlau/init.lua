-- My Lovely Autocomplete (mlau)
-- A lightweight, native Neovim completion plugin with LSP integration

local M = {}

local completion = require('mlau.completion')
local docs = require('mlau.docs')

-- Default configuration
M.config = {
	enabled = true,
	auto_trigger = true,
	debounce_delay = 100,
	max_items = 50,
	min_chars = 2,  -- Minimum characters before showing completions
	fuzzy_matching = false,  -- Use prefix-only matching (more predictable)
	trigger_characters = { '.', ':', '(', '"', '/' },
	show_kind_name = false,

	-- Keybindings
	keys = {
		manual_trigger = '<C-Space>',
		confirm = '<CR>',
		cancel = '<C-e>',
		prev = '<Up>',
		next = '<Down>',
	},

	-- Documentation preview
	docs = {
		enabled = true,
		max_width = 60,
		max_height = 20,
		border = 'rounded',
	},
}

-- State
M.state = {
	enabled = true,
	autocmd_ids = {},
}

-- Setup function
function M.setup(user_config)
	-- Merge user config with defaults
	M.config = vim.tbl_deep_extend('force', M.config, user_config or {})

	-- Setup modules
	completion.setup({
		debounce_delay = M.config.debounce_delay,
		max_items = M.config.max_items,
		min_chars = M.config.min_chars,
		fuzzy_matching = M.config.fuzzy_matching,
		trigger_characters = M.config.trigger_characters,
		show_kind_name = M.config.show_kind_name,
	})

	docs.setup(M.config.docs)

	-- Setup autocmds and keybindings
	M.setup_autocmds()
	M.setup_keybindings()

	-- Create user commands
	M.setup_commands()
end

-- Setup autocmds for auto-completion
function M.setup_autocmds()
	local group = vim.api.nvim_create_augroup('MLAUCompletion', { clear = true })

	-- Auto-trigger on typing
	if M.config.auto_trigger then
		local autocmd_id = vim.api.nvim_create_autocmd('InsertCharPre', {
			group = group,
			callback = function()
				if not M.state.enabled then
					return
				end

				local char = vim.v.char
				if completion.should_trigger(char) then
					vim.schedule(function()
						completion.trigger_completion()
					end)
				end
			end,
		})
		table.insert(M.state.autocmd_ids, autocmd_id)
	end

	-- Handle completion done
	local done_autocmd = vim.api.nvim_create_autocmd('CompleteDone', {
		group = group,
		callback = function()
			completion.on_completion_done()
		end,
	})
	table.insert(M.state.autocmd_ids, done_autocmd)

	-- Cancel on insert leave
	local leave_autocmd = vim.api.nvim_create_autocmd('InsertLeave', {
		group = group,
		callback = function()
			completion.cancel()
		end,
	})
	table.insert(M.state.autocmd_ids, leave_autocmd)

	-- Show docs when navigating completion menu
	local menu_autocmd = vim.api.nvim_create_autocmd('TextChangedP', {
		group = group,
		callback = function()
			if M.config.docs.enabled then
				vim.schedule(function()
					completion.show_docs_for_selected()
				end)
			end
		end,
	})
	table.insert(M.state.autocmd_ids, menu_autocmd)
end

-- Setup keybindings
function M.setup_keybindings()
	-- Manual trigger
	vim.keymap.set('i', M.config.keys.manual_trigger, function()
		completion.request_completion()
	end, { desc = 'MLAU: Trigger completion' })

	-- Confirm selection (Enter)
	vim.keymap.set('i', M.config.keys.confirm, function()
		if vim.fn.pumvisible() == 1 then
			return '<C-y>'
		else
			return '<CR>'
		end
	end, { expr = true, desc = 'MLAU: Confirm completion' })

	-- Cancel (Esc)
	vim.keymap.set('i', M.config.keys.cancel, function()
		if vim.fn.pumvisible() == 1 then
			completion.cancel()
			return '<C-e>'
		else
			return '<C-e>'
		end
	end, { expr = true, desc = 'MLAU: Cancel completion' })

	-- Navigate up
	vim.keymap.set('i', M.config.keys.prev, function()
		if vim.fn.pumvisible() == 1 then
			return '<C-p>'
		else
			return '<Up>'
		end
	end, { expr = true, desc = 'MLAU: Previous item' })

	-- Navigate down
	vim.keymap.set('i', M.config.keys.next, function()
		if vim.fn.pumvisible() == 1 then
			return '<C-n>'
		else
			return '<Down>'
		end
	end, { expr = true, desc = 'MLAU: Next item' })
end

-- Setup user commands
function M.setup_commands()
	-- Toggle completion
	vim.api.nvim_create_user_command('MLAUToggle', function()
		M.toggle()
	end, { desc = 'Toggle MLAU completion' })

	-- Enable completion
	vim.api.nvim_create_user_command('MLAUEnable', function()
		M.enable()
	end, { desc = 'Enable MLAU completion' })

	-- Disable completion
	vim.api.nvim_create_user_command('MLAUDisable', function()
		M.disable()
	end, { desc = 'Disable MLAU completion' })

	-- Show info
	vim.api.nvim_create_user_command('MLAUInfo', function()
		M.info()
	end, { desc = 'Show MLAU info' })
end

-- Toggle completion
function M.toggle()
	if M.state.enabled then
		M.disable()
	else
		M.enable()
	end
end

-- Enable completion
function M.enable()
	M.state.enabled = true
	print('MLAU: Completion enabled')
end

-- Disable completion
function M.disable()
	M.state.enabled = false
	completion.cancel()
	print('MLAU: Completion disabled')
end

-- Show plugin info
function M.info()
	local info = {
		'My Lovely Autocomplete (MLAU)',
		'',
		'Status: ' .. (M.state.enabled and 'Enabled' or 'Disabled'),
		'Auto-trigger: ' .. (M.config.auto_trigger and 'Yes' or 'No'),
		'Documentation: ' .. (M.config.docs.enabled and 'Yes' or 'No'),
		'Debounce delay: ' .. M.config.debounce_delay .. 'ms',
		'Max items: ' .. M.config.max_items,
		'',
		'Keybindings:',
		'  Manual trigger: ' .. M.config.keys.manual_trigger,
		'  Confirm: ' .. M.config.keys.confirm,
		'  Cancel: ' .. M.config.keys.cancel,
		'  Navigate: ' .. M.config.keys.prev .. '/' .. M.config.keys.next,
	}
	print(table.concat(info, '\n'))
end

return M
