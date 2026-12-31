function cleangitbranch --description "Interactively force-delete selected local branches"
    if not command -q git
        echo "cleangitbranch requires git." >&2
        return 127
    end
    set -l rows (git for-each-ref --format='%(worktreepath) %(refname:short)' refs/heads)
    if test $status -ne 0
        echo "Not in a Git repository or failed to list branches." >&2
        return 1
    end

    # Branches checked out in any worktree start with that worktree path instead of a space.
    set -l candidates
    for row in $rows
        if string match -q ' *' -- "$row"
            set -a candidates (string sub --start 2 -- "$row")
        end
    end
    if test (count $candidates) -eq 0
        echo "No deletable local branches are available."
        return 0
    end

    set -l selected (__select_branch 'Branches to force-delete> ' yes $candidates)
    or return
    test (count $selected) -gt 0; or return 0

    printf 'Force-deleting selected branch: %s\n' $selected
    for branch in $selected
        git branch -D -- "$branch"
        or return
    end
end
