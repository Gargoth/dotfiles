function __select_branch --argument-names prompt multi
    if not command -q gum
        echo "Branch selection requires gum." >&2
        return 127
    end
    set -l args $argv[3..-1]
    set -l gum_args --fuzzy --header="$prompt"
    if test "$multi" = yes
        set -a gum_args --no-limit
    else
        set -a gum_args --limit=1
        if test (count $args) -gt 1; and test "$args[1]" = --query
            set -a gum_args --value "$args[2]"
            set args $args[3..-1]
        end
    end
    if test (count $args) -eq 0
        echo "No branches available to select." >&2
        return 1
    end
    printf '%s\n' $args | gum filter $gum_args
    set -l picker_status $status
    if test $picker_status -eq 130; or test $picker_status -eq 1
        return 0
    end
    return $picker_status
end
