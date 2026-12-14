-- This file reads the `current_theme` environment variable
-- and automatically sets the colorscheme to where it maps to if it exists.

local default_colorscheme = 'catppuccin'

local colorscheme_map = {
    ['catppuccin'] = 'catppuccin-mocha',
    ['gruvbox'] = 'gruvbox',
}

vim.cmd.colorscheme(colorscheme_map[vim.env.current_theme] or colorscheme_map[default_colorscheme])
