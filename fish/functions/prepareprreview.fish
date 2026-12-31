function prepareprreview --description "Prepare an origin/HEAD (or origin/main) comparison as an unstaged review diff on temp"
    if test (count $argv) -ne 0
        echo "Usage: prepareprreview" >&2
        return 2
    end
    set -l base_ref (git symbolic-ref --quiet --short refs/remotes/origin/HEAD)
    if test $status -ne 0; or test -z "$base_ref"
        set base_ref origin/main
    end
    temp "$base_ref"
end
