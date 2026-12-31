function temp --description "Create temp and reset the last N commits or a target ref into the working tree"
    if test (count $argv) -gt 1
        echo "Usage: temp [non-negative-commit-count | git-ref] (default: 1)" >&2
        return 2
    end
    set -l target_arg 1
    if test (count $argv) -eq 1
        set target_arg $argv[1]
    end
    set -l target "$target_arg"
    if string match -rq '^[0-9]+$' -- "$target_arg"
        set target "HEAD~$target_arg"
    else if string match -q -- '-*' "$target_arg"
        echo "Target ref cannot start with '-': $target_arg" >&2
        return 2
    end

    set -l original_branch (git symbolic-ref --quiet --short HEAD)
    or begin
        echo "Start from a named branch, not detached HEAD." >&2
        return 1
    end
    set -l dirty_state (git status --porcelain)
    or return
    if test (count $dirty_state) -gt 0
        echo "Commit or save your working tree changes before creating temp." >&2
        return 1
    end
    if git show-ref --verify --quiet refs/heads/temp
        echo "Branch 'temp' already exists; review or clean it explicitly first." >&2
        return 1
    end
    git rev-parse --verify "$target^{commit}" >/dev/null; or return

    git switch -c temp; or return
    if not git config branch.temp.dotfiles-return-to "$original_branch"
        git switch "$original_branch"; and git branch -D -- temp
        return 1
    end
    if not git reset --mixed "$target"
        echo "Failed to prepare temp; return to $original_branch and remove temp after inspection." >&2
        return 1
    end
end
