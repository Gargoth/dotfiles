set -l config_home "$HOME/.config"
if set -q XDG_CONFIG_HOME; and test -n "$XDG_CONFIG_HOME"
    set config_home "$XDG_CONFIG_HOME"
end
if test -r "$config_home/ghostty/theme-current"
    set -l ghostty_theme (string trim -- (command cat "$config_home/ghostty/theme-current"))
    if set -l selected_theme (_dotfiles_ghostty_theme line "$ghostty_theme")
        set -gx current_theme "$selected_theme"
    end
end
