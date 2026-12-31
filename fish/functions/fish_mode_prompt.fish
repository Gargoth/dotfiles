function fish_mode_prompt
    test "$fish_key_bindings" != fish_default_key_bindings; or return
    set -l vi_color normal
    set -l vi_symbol
    switch $fish_bind_mode
        case default
            set vi_color $fish_color_command
            set vi_symbol N
        case insert
            set vi_color $fish_color_operator
            set vi_symbol I
        case replace replace_one
            set vi_color $fish_color_error
            set vi_symbol R
        case visual
            set vi_color $fish_color_search_match
            set vi_symbol V
    end
    set -l fg (set_color $vi_color)
    set -l reset (set_color normal)
    printf '%s %s %s ' "$fg" "$vi_symbol" "$reset"
end
