function tempstack --description "Prepare the current stack layer as an unstaged review diff on temp"
    if test (count $argv) -ne 0
        echo "Usage: tempstack" >&2
        return 2
    end
    git symbolic-ref --quiet --short HEAD >/dev/null
    or begin
        echo "Start from a named branch, not detached HEAD." >&2
        return 1
    end

    set -l branch_tips (git for-each-ref --format='%(objectname)' refs/heads)
    or return
    set -l commits (git rev-list --first-parent HEAD)
    or return
    set -l count 0
    for commit in $commits[2..]
        set count (math $count + 1)
        if contains -- $commit $branch_tips
            echo "Preparing $count commit(s) above $commit."
            temp $count
            return $status
        end
    end
    echo "No older local branch tip found on the first-parent history." >&2
    return 1
end
