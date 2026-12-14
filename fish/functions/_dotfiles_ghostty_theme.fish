function _dotfiles_ghostty_theme
    set -l names gruvbox catppuccin
    set -l lines 'theme = Gruvbox Dark' 'theme = Catppuccin Mocha'
    switch "$argv[1]"
        case name
            set -l index (contains -i -- "$argv[2]" $names); or return 1
            echo "$lines[$index]"
        case line
            set -l index (contains -i -- "$argv[2]" $lines); or return 1
            echo "$names[$index]"
        case '*'
            return 1
    end
end
