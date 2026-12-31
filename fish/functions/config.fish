function config
    if test (count $argv) -gt 1
        echo "Usage: config [path]" >&2
        return 2
    end
    cd -- "$HOME/repos/dotfiles/$argv[1]"
end
