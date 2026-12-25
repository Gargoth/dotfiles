function __select_branch --argument-names prompt multi
    if not command -q gum
        echo "Branch selection requires gum." >&2
        return 127
    end
    set -l args $argv[3..-1]
    set -l initial
    if test "$multi" != yes
        if test (count $args) -gt 0; and test "$args[1]" = --query
            set initial --value "$args[2]"
            set args $args[3..-1]
        end
    end
    set -l candidates $args
    if test (count $candidates) -eq 0
        echo "No branches available to select." >&2
        return 1
    end
    set -l limit --limit=1
    if test "$multi" = yes
        set limit --no-limit
    end
    set -g __dotfiles_selected_branches (printf '%s\n' $candidates | gum filter --fuzzy $limit --header="$prompt" $initial)
    set -l picker_status $status
    if test $picker_status -ne 0
        set -e __dotfiles_selected_branches
        if test $picker_status -eq 130; or test $picker_status -eq 1
            return 0
        end
        return $picker_status
    end
end
