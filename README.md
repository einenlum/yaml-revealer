# Yaml Revealer

**Yaml Revealer** is a vim plugin which allows you to handle the full tree structure of a Yaml key.

If you often use Yaml files, you know they are very readable at the beginning, but also that they can become a bit harder to read when becoming longer and longer… **Yaml Revealer** is here to guide you when you're lost.

![demo gif](https://user-images.githubusercontent.com/5675200/40068961-32d58f2a-586a-11e8-8db4-4da212f2f3b1.gif)

## Features

### Reveal the full tree structure of a key

    myRoot:
        firstChild:
            myVar: "foo"
        secondChild:
            myVar:
               foo: "foo"
            myVar2:
               foo: "foo"
               bar: "bar"
    >          specialKey: "Hi"

Moving to the indicated line will automatically make vim echo

    myRoot > secondChild > myVar2

### Search for a specific key

Typing `:call SearchYamlKey()` will display a prompt to search a specific key.

    Search for a Yaml key:

Searching for

    myVar2>specialKey

or

    myvar2 > specialKey

will find the concerned line.

## Requirements

This plugin requires vim version superior to `8.0.1630` or neovim.

## Configuration

- You can configure the separator between the keys by setting the variable
```vim
  `g:yaml_revealer_separator`. Default is `>`

  (Compatibility note: `g:yaml_revealer_seperator` is also accepted, but
  `g:yaml_revealer_separator` is the preferred spelling.)

- If you prefer a compact path with no spaces around the separator (e.g.
  `parent>child>grandchild` instead of `parent > child > grandchild`), set:

```vim
let g:yaml_revealer_compact_separator = 1
```

- If you want the path to include the current key under the cursor (not just
  its ancestors), set:

```vim
let g:yaml_revealer_include_current_key = 1
```

- If you want list paths to include the current list item index (e.g.
  `managedNamespaces[0]`, `volumes[0]`), set:

```vim
let g:yaml_revealer_list_item_names = 1
```

- By default, a list indicator (`[]`) is added to the path. This can be removed
  by setting `g:yaml_revealer_list_indicator` to 0

- You can configure how the YAML path is displayed by setting
  `g:yaml_revealer_display_mode`. Available options:
  - `'echo'` (default): Display path in the command line
  - `'virtual'`: Show path as virtual text at the end of the current line (Neovim only)
  - `'statusline'`: Store path in a variable for status line integration

- You can limit the maximum display width of YAML paths to prevent the "Press ENTER"
  prompt in Vim by setting `g:yaml_revealer_max_width`. Set to 0 (default) for no
  truncation, or any positive number to limit path width. Paths exceeding this
  width will be truncated with "..." appended.

### Display Mode Examples

**Virtual text mode (recommended for Neovim):**
```vim
let g:yaml_revealer_display_mode = 'virtual'
```

(or `g:yaml_revealer_display_mode = 'virtual'` in lua config)

Shows the YAML path as subtle text at the end of the current line.

**Status line integration:**
```vim
let g:yaml_revealer_display_mode = 'statusline'
```

(or `g:yaml_revealer_display_mode = 'statusline'` in lua config)

Then add `%{YamlRevealerStatusLine()}` to your status line configuration.

If you use [lualine](https://github.com/nvim-lualine/lualine.nvim), you can add this to your config:

```lua
{
    function()
        return vim.fn.YamlRevealerStatusLine()
    end,
    cond = function()
        return vim.bo.filetype == "yaml"
    end,
},
```

**Enhanced echo mode:**
```vim
let g:yaml_revealer_display_mode = 'echo'
```

(or `g:yaml_revealer_display_mode = 'echo'` in lua config)

Uses highlighted echo messages that are more visible than the default.

**Truncation configuration:**
```vim
" Limit path display to 80 characters to prevent "Press ENTER" prompts
let g:yaml_revealer_max_width = 80
```

(or `g:yaml_revealer_max_width = 80` in lua config)

Prevents long YAML paths from wrapping and causing Vim's "Press ENTER" prompt.

## Installation

### Vundle Installation

Add `Plugin 'Einenlum/yaml-revealer'` to your `.vimrc`, reload your config and run a `PluginInstall`.

### vim-plug Installation

Add `Plug 'Einenlum/yaml-revealer'` to your `.vimrc`, reload your config and run a `:PlugInstall`.

### Lazy.nvim Installation

```lua
{
  'Einenlum/yaml-revealer',
  config = function()
    -- Recommended for Neovim users
    vim.g.yaml_revealer_display_mode = 'virtual'
  end,
  ft = 'yaml',
}
```

## Credits

- Thanks to [@PedroTroller](https://github.com/PedroTroller) for his useful help :).
- Thanks to [@ezpuzz](https://github.com/ezpuzz) for improving performance.
- Thanks to [@mosheavni](https://github.com/mosheavni) for adding lists support.
