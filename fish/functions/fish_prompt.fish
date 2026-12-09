function fish_prompt --description 'Dotfiles prompt'
  if test -n "$VIRTUAL_ENV_PROMPT"
    set -f venv_prompt "($VIRTUAL_ENV_PROMPT) "
  end
    echo -e "$_dotfiles_prompt_color_pwd$dotfiles_prompt_prefix_pwd$_dotfiles_prompt_color_pwd$_dotfiles_prompt_pwd$dotfiles_prompt_color_normal $_dotfiles_prompt_color_git$$_dotfiles_prompt_git$venv_prompt$dotfiles_prompt_color_normal$_dotfiles_prompt_color_duration$_dotfiles_prompt_cmd_duration$dotfiles_prompt_color_normal$_dotfiles_prompt_status$dotfiles_prompt_color_normal "
end
