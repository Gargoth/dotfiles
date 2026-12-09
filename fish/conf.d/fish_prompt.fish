status is-interactive || exit

set --global _dotfiles_prompt_git _dotfiles_prompt_git_$fish_pid

function $_dotfiles_prompt_git --on-variable $_dotfiles_prompt_git
    commandline --function repaint
end

function _dotfiles_prompt_pwd --on-variable PWD --on-variable dotfiles_prompt_ignored_git_paths --on-variable fish_prompt_pwd_dir_length
    set --local git_root (command git --no-optional-locks rev-parse --show-toplevel 2>/dev/null)
    set --local git_base (string replace --all --regex -- "^.*/" "" "$git_root")
    set --local path_sep /

    test "$fish_prompt_pwd_dir_length" = 0 && set path_sep

    if set --query git_root[1] && ! contains -- $git_root $dotfiles_prompt_ignored_git_paths
        set --erase _dotfiles_prompt_skip_git_prompt
    else
        set --global _dotfiles_prompt_skip_git_prompt
    end

    set --global _dotfiles_prompt_pwd (
        string replace --ignore-case -- ~ \~ $PWD |
        string replace -- "/$git_base/" /:/ |
        string replace --regex --all -- "(\.?[^/]{"(
            string replace --regex --all -- '^$' 1 "$fish_prompt_pwd_dir_length"
        )"})[^/]*/" "\$1$path_sep" |
        string replace -- : "$git_base" |
        string replace --regex -- '([^/]+)$' "\x1b[1m\$1\x1b[22m" |
        string replace --regex --all -- '(?!^/$)/|^$' "\x1b[2m/\x1b[22m"
    )
end

function _dotfiles_prompt_postexec --on-event fish_postexec
    set --local last_status $pipestatus
    set --global _dotfiles_prompt_status "$_dotfiles_prompt_newline$_dotfiles_prompt_color_prompt$dotfiles_prompt_symbol_prompt"

    for code in $last_status
        if test $code -ne 0
            set --global _dotfiles_prompt_status "$_dotfiles_prompt_color_error| "(echo $last_status)" $_dotfiles_prompt_newline$_dotfiles_prompt_color_prompt$_dotfiles_prompt_color_error$dotfiles_prompt_symbol_prompt"
            break
        end
    end

    test "$CMD_DURATION" -lt $dotfiles_prompt_cmd_duration_threshold && set _dotfiles_prompt_cmd_duration && return

    set --local secs (math --scale=1 $CMD_DURATION/1000 % 60)
    set --local mins (math --scale=0 $CMD_DURATION/60000 % 60)
    set --local hours (math --scale=0 $CMD_DURATION/3600000)

    set --local out

    test $hours -gt 0 && set --local --append out $hours"h"
    test $mins -gt 0 && set --local --append out $mins"m"
    test $secs -gt 0 && set --local --append out $secs"s"

    set --global _dotfiles_prompt_cmd_duration "$dotfiles_prompt_prefix_duration$out "
end

function _dotfiles_prompt_prompt --on-event fish_prompt
    set --query _dotfiles_prompt_status || set --global _dotfiles_prompt_status "$_dotfiles_prompt_newline$_dotfiles_prompt_color_prompt$dotfiles_prompt_symbol_prompt"
    set --query _dotfiles_prompt_pwd || _dotfiles_prompt_pwd

    command kill $_dotfiles_prompt_last_pid 2>/dev/null

    set --query _dotfiles_prompt_skip_git_prompt && set $_dotfiles_prompt_git && return

    fish --private --command "
        set branch (
            command git symbolic-ref --short HEAD 2>/dev/null ||
            command git describe --tags --exact-match HEAD 2>/dev/null ||
            command git rev-parse --short HEAD 2>/dev/null |
                string replace --regex -- '(.+)' '@\$1'
        )

        test -z \"\$$_dotfiles_prompt_git\" && set --universal $_dotfiles_prompt_git \"\$branch \"

        ! command git diff-index --quiet HEAD 2>/dev/null ||
            count (command git ls-files --others --exclude-standard) >/dev/null && set info \"$dotfiles_prompt_symbol_git_dirty\"

        for fetch in $dotfiles_prompt_fetch false
            command git rev-list --count --left-right @{upstream}...@ 2>/dev/null |
                read behind ahead

            switch \"\$behind \$ahead\"
                case \" \" \"0 0\"
                case \"0 *\"
                    set upstream \" $dotfiles_prompt_symbol_git_ahead\$ahead\"
                case \"* 0\"
                    set upstream \" $dotfiles_prompt_symbol_git_behind\$behind\"
                case \*
                    set upstream \" $dotfiles_prompt_symbol_git_ahead\$ahead $dotfiles_prompt_symbol_git_behind\$behind\"
            end

            set --universal $_dotfiles_prompt_git \"$dotfiles_prompt_prefix_git\$branch\$info\$upstream \"

            test \$fetch = true && command git fetch --no-tags 2>/dev/null
        end
    " &

    set --global _dotfiles_prompt_last_pid $last_pid
end

function _dotfiles_prompt_fish_exit --on-event fish_exit
    set --erase $_dotfiles_prompt_git
end

set --global dotfiles_prompt_color_normal (set_color normal)

for color in dotfiles_prompt_color_{pwd,git,error,prompt,duration,beginning}
    function $color --on-variable $color --inherit-variable color
        set --query $color && set --global _$color (set_color $$color)
    end && $color
end

function dotfiles_prompt_multiline --on-variable dotfiles_prompt_multiline
    if test "$dotfiles_prompt_multiline" = true
        set --global _dotfiles_prompt_newline "\n"
    else
        set --global _dotfiles_prompt_newline ""
    end
end && dotfiles_prompt_multiline

set --query dotfiles_prompt_color_error || set --global dotfiles_prompt_color_error $fish_color_error
set --query dotfiles_prompt_symbol_prompt || set --global dotfiles_prompt_symbol_prompt ❱
set --query dotfiles_prompt_symbol_git_dirty || set --global dotfiles_prompt_symbol_git_dirty •
set --query dotfiles_prompt_symbol_git_ahead || set --global dotfiles_prompt_symbol_git_ahead 
set --query dotfiles_prompt_symbol_git_behind || set --global dotfiles_prompt_symbol_git_behind 
set --query dotfiles_prompt_multiline || set --global dotfiles_prompt_multiline false
set --query dotfiles_prompt_cmd_duration_threshold || set --global dotfiles_prompt_cmd_duration_threshold 1000

set --global dotfiles_prompt_color_beginning brwhite
set --global dotfiles_prompt_color_prompt white
set --global dotfiles_prompt_color_error red
set --global dotfiles_prompt_color_pwd cyan
set --global dotfiles_prompt_color_git yellow
set --global dotfiles_prompt_color_duration white
set --global dotfiles_prompt_multiline true

# OS-specific icon
switch (uname)
    case Linux
      set --global dotfiles_prompt_prefix_beginning "󰌽 "
    case Darwin
      set --global dotfiles_prompt_prefix_beginning " "
    case '*'
      # TODO: Figure this out
end

set --global dotfiles_prompt_prefix_git " "
# set --global dotfiles_prompt_prefix_pwd "  "
set --global dotfiles_prompt_prefix_duration "󰅐 "
