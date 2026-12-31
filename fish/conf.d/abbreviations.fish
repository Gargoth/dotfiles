if status is-interactive
    # eza
    abbr --add ls 'eza --color=auto --group-directories-first --icons'
    abbr --add la 'eza -a --color=auto --group-directories-first --icons'
    abbr --add ll 'eza -l --color=auto --group-directories-first --icons'
    abbr --add lt 'eza -T --color=auto --group-directories-first --icons --ignore-glob="node_modules|venv|__pycache__"'
    abbr --add ldir 'eza -d --color=auto --group-directories-first --icons'

    # git
    abbr --add gs 'git status'
    abbr --add ga 'git add'
    abbr --add ga. 'git add .'
    abbr --add gc 'git commit'
    abbr --add gf 'git fetch'
    abbr --add gps 'git push'
    abbr --add gpl 'git pull'
    abbr --add gd 'git diff'
    abbr --add gd1 'git diff HEAD~1 HEAD --'
    abbr --add gr 'git restore'
    abbr --add gl 'git log --decorate --oneline --graph'
    abbr --add glb 'git log --decorate --oneline --graph --branches'
    abbr --add gswc 'git switch -c'
    abbr --add grs 'git restore --staged'
    abbr --add preparebranchreview 'temp 1'

    # tmux
    abbr --add tm 'tmux'
    abbr --add tma 'tmux a'
    abbr --add tmks 'tmux kill-server'
    abbr --add tms 'tmux list-sessions'

    # herdr
    abbr --add hda 'herdr'
    abbr --add hdks 'herdr server stop'

    # multipass
    if type -q multipass
        abbr --add mp 'multipass'
    end
end
