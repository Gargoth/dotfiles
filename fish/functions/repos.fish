function repos
    if test (count $argv) -gt 1
        echo "Usage: repos [directory]" >&2
        return 2
    end
    cd -- "$HOME/repos/$argv[1]"
end
