status is-interactive || exit

function _dotfiles_text_expansions --on-variable fish_key_bindings
    set -l modes
    if test "$fish_key_bindings" = fish_default_key_bindings
        set modes default insert
    else
        set modes insert default
    end

    bind --mode $modes[1] . _dotfiles_expand_dots
    bind --mode $modes[1] ! _dotfiles_expand_bang
    bind --mode $modes[1] '$' _dotfiles_expand_lastarg
    bind --mode $modes[2] --erase . ! '$'
end

_dotfiles_text_expansions
