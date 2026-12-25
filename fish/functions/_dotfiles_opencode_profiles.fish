function _dotfiles_opencode_profiles --description 'List available OpenCode profile names'
    set -l config_home "$HOME/.config"
    if set -q XDG_CONFIG_HOME; and test -n "$XDG_CONFIG_HOME"
        set config_home "$XDG_CONFIG_HOME"
    end
    for file in "$config_home/opencode/profiles"/*.json
        if test -f "$file"
            set -l name (string replace -r '^.*/' '' -- "$file")
            string replace -r '\.json$' '' -- "$name"
        end
    end
end
