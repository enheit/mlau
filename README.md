# MLAU - My Lovely Autocomplete

A lightweight, native Neovim completion plugin with LSP integration.

## Features

- 🚀 Native Neovim completion using `vim.fn.complete()`
- 🔤 LSP completion with descriptive icons (func, val, class, meth, etc.)
- 📝 **Function signatures** - Shows parameters inline (e.g., `func getUserById(id: number)`)
- 📖 **Popup preview** - Full signature + documentation in info popup
- ⚡ Auto-trigger on typing with debouncing
- 🔍 Smart prefix filtering (only shows items that start with what you type)
- 🎯 Minimum character threshold to avoid showing everything
- 🎨 Works seamlessly with mltb/mlts themes
- ⌨️  Intuitive keybindings (Arrow keys, Enter, Esc)

## Installation

The plugin is already installed at `~/.local/share/nvim/site/pack/core/opt/mlau/`

Add to your `init.lua`:

```lua
vim.cmd.packadd('mlau')

require('mlau').setup({
	enabled = true,
	auto_trigger = true,
	debounce_delay = 100,
	max_items = 50,
	min_chars = 2,
	fuzzy_matching = false,  -- Strict prefix matching (recommended)
	docs = {
		enabled = true,
		max_width = 60,
		max_height = 20,
		border = 'rounded',
	},
})
```

## Usage

### Auto-completion

Just start typing! MLAU will automatically trigger LSP completion when you:
- Type alphanumeric characters
- Type trigger characters (`.`, `:`, `(`, `"`, `/`)

### Manual Trigger

Press `<C-Space>` to manually trigger completion.

### Navigation

- `<Up>` / `<Down>` - Navigate through completion items
- `<Enter>` - Confirm selection
- `<Esc>` or `<C-e>` - Cancel completion

### Function Signatures

For functions, methods, and constructors, MLAU shows:

1. **Inline parameters** - Parameters appear directly in the completion list:
   ```
   func getUserById(id: number)
   meth calculateSum(a: number, b: number)
   ```

2. **Popup preview** - Full signature + documentation in an info popup:
   - Shows complete function signature
   - Includes JSDoc/TSDoc documentation
   - Updates as you navigate through items

**Note:** The popup appears automatically when you select a completion item. If parameters are too long (>40 chars), they're truncated with "..." in the inline display, but the full signature is always shown in the popup.

### Commands

- `:MLAUToggle` - Toggle MLAU on/off
- `:MLAUEnable` - Enable MLAU
- `:MLAUDisable` - Disable MLAU
- `:MLAUInfo` - Show plugin info and status

## Configuration

### Default Configuration

```lua
{
	enabled = true,
	auto_trigger = true,
	debounce_delay = 100,
	max_items = 50,
	min_chars = 2,  -- Minimum characters before showing completions
	fuzzy_matching = false,  -- Use strict prefix matching (recommended)
	trigger_characters = { '.', ':', '(', '"', '/' },
	show_kind_name = false,

	keys = {
		manual_trigger = '<C-Space>',
		confirm = '<CR>',
		cancel = '<C-e>',
		prev = '<Up>',
		next = '<Down>',
	},

	docs = {
		enabled = true,
		max_width = 60,
		max_height = 20,
		border = 'rounded',
	},
}
```

### Customization

Override any options in your setup call:

```lua
require('mlau').setup({
	debounce_delay = 200,   -- Slower trigger
	max_items = 30,         -- Fewer items
	min_chars = 3,          -- Require 3 characters before showing
	fuzzy_matching = true,  -- Enable fuzzy matching (less strict)
	docs = {
		enabled = false,    -- Disable docs preview
	},
})
```

### Filtering Behavior

**Prefix Matching (default, fuzzy_matching = false):**
- Type `sum` → only matches `sumNumbers`, `summary`, etc. (items starting with "sum")
- Type `calc` → only matches `calculateSum`, `calculator`, etc.
- Most predictable and fast
- **Won't match unrelated items** like "sum" → "onsubmit"

**Fuzzy Matching (fuzzy_matching = true):**
- Allows small gaps between characters (max 1 character gap)
- Type `usNa` → matches `userName` (gap of 2 between 'us' and 'Na')
- Still rejects bad matches like "sum" → "onsubmit" (gaps too large)
- Slightly slower but more flexible

**Minimum Characters:**
- Set `min_chars = 2` (default) to avoid showing all items on first character
- Completions only appear after typing the minimum number of characters
- Trigger characters (`.`, `:`, `(`) bypass this requirement

**Recommended:** Keep `fuzzy_matching = false` for most accurate results.

## Completion Icons

MLAU displays descriptive icons for different completion kinds:

| Kind | Icon | Kind | Icon |
|------|------|------|------|
| Function | `func` | Variable | `val` |
| Method | `meth` | Class | `class` |
| Constructor | `ctor` | Interface | `iface` |
| Field | `field` | Property | `prop` |
| Module | `mod` | Enum | `enum` |
| Keyword | `keyw` | Snippet | `snip` |
| Constant | `const` | Struct | `struct` |

## Theme Integration

MLAU uses standard Neovim highlight groups that automatically work with your theme:

- `Pmenu` - Completion menu background
- `PmenuSel` - Selected item
- `PmenuSbar` - Scrollbar
- `FloatBorder` - Documentation window border
- `NormalFloat` - Documentation window content

These are automatically styled by mltb/mlts themes.

## Requirements

- Neovim 0.11+
- LSP configured (ts_ls, lua_ls, etc.)
- `completeopt` should include `menuone,noselect,popup`

## Architecture

MLAU is built with simplicity and performance in mind:

- **Native completion** - Uses `vim.fn.complete()` (no custom popup rendering)
- **Async LSP** - Non-blocking LSP requests with debouncing
- **Modular design** - Separate modules for completion, docs, and icons
- **Minimal dependencies** - Only requires native Neovim APIs

## Files

```
mlau/
├── lua/mlau/
│   ├── init.lua         # Main setup and autocmds
│   ├── completion.lua   # LSP completion logic
│   ├── icons.lua        # Completion kind icons
│   └── docs.lua         # Documentation preview
└── plugin/mlau.vim      # Plugin entry point
```

## License

Part of the "My Lovely" plugin suite.
