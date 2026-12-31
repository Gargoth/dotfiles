function gca
    if test (count $argv) -gt 0
        git commit --amend "--message="(string join ' ' -- $argv)
    else
        git commit --amend
    end
end
