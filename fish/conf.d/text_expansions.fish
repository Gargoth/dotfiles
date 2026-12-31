status is-interactive || exit

bind --mode insert . _dotfiles_expand_dots
bind --mode insert ! _dotfiles_expand_bang
bind --mode insert '$' _dotfiles_expand_lastarg
