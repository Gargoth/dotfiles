function gac
    git add .; or return
    if test (count $argv) -gt 0
        git commit "--message="(string join ' ' -- $argv)
    else
        git commit
    end
end
