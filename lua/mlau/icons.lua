-- My Lovely Autocomplete (mlau) - Icons Module
-- Maps LSP CompletionItemKind to display icons

local M = {}

-- LSP CompletionItemKind enum (1-25)
-- https://microsoft.github.io/language-server-protocol/specifications/lsp/3.17/specification/#completionItemKind
M.kind_icons = {
	[1] = 'text',   -- Text
	[2] = 'meth',   -- Method
	[3] = 'func',   -- Function
	[4] = 'ctor',   -- Constructor
	[5] = 'field',  -- Field
	[6] = 'val',    -- Variable
	[7] = 'class',  -- Class
	[8] = 'iface',  -- Interface
	[9] = 'mod',    -- Module
	[10] = 'prop',  -- Property
	[11] = 'unit',  -- Unit
	[12] = 'value', -- Value
	[13] = 'enum',  -- Enum
	[14] = 'keyw',  -- Keyword
	[15] = 'snip',  -- Snippet
	[16] = 'color', -- Color
	[17] = 'file',  -- File
	[18] = 'ref',   -- Reference
	[19] = 'dir',   -- Folder
	[20] = 'emem',  -- EnumMember
	[21] = 'const', -- Constant
	[22] = 'struct',-- Struct
	[23] = 'event', -- Event
	[24] = 'op',    -- Operator
	[25] = 'type',  -- TypeParameter
}

M.kind_names = {
	[1] = 'Text',
	[2] = 'Method',
	[3] = 'Function',
	[4] = 'Constructor',
	[5] = 'Field',
	[6] = 'Variable',
	[7] = 'Class',
	[8] = 'Interface',
	[9] = 'Module',
	[10] = 'Property',
	[11] = 'Unit',
	[12] = 'Value',
	[13] = 'Enum',
	[14] = 'Keyword',
	[15] = 'Snippet',
	[16] = 'Color',
	[17] = 'File',
	[18] = 'Reference',
	[19] = 'Folder',
	[20] = 'EnumMember',
	[21] = 'Constant',
	[22] = 'Struct',
	[23] = 'Event',
	[24] = 'Operator',
	[25] = 'TypeParameter',
}

-- Get icon for a completion item kind
function M.get_icon(kind)
	if type(kind) == 'number' then
		return M.kind_icons[kind] or '?'
	end
	return '?'
end

-- Get kind name for a completion item kind
function M.get_kind_name(kind)
	if type(kind) == 'number' then
		return M.kind_names[kind] or 'Unknown'
	end
	return 'Unknown'
end

-- Format icon with kind name (optional)
function M.format_kind(kind, show_name)
	local icon = M.get_icon(kind)
	if show_name then
		return string.format('%s %s', icon, M.get_kind_name(kind))
	end
	return icon
end

return M
