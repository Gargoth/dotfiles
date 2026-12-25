function ocprofile
    if test (count $argv) -gt 1
        echo "Usage: ocprofile [profile]" >&2
        return 2
    end

    set -l config_home "$HOME/.config"
    if set -q XDG_CONFIG_HOME; and test -n "$XDG_CONFIG_HOME"
        set config_home "$XDG_CONFIG_HOME"
    end
    set -l opencode_dir "$config_home/opencode"
    set -l profiles
    for file in "$opencode_dir/profiles"/*.json
        if test -f "$file"
            set -l name (string replace -r '^.*/' '' -- "$file")
            set -a profiles (string replace -r '\.json$' '' -- "$name")
        end
    end
    if test (count $profiles) -eq 0
        echo "No OpenCode profiles found in $opencode_dir/profiles." >&2
        return 1
    end

    set -l profile
    if test (count $argv) -eq 1
        set profile "$argv[1]"
    else if not command -q fzf
        echo "Selecting an OpenCode profile requires fzf; pass a profile name." >&2
        return 127
    else
        set profile (printf '%s\n' $profiles | fzf --tmux --prompt='OpenCode profile> ')
        set -l picker_status $status
        if test $picker_status -eq 130; or test $picker_status -eq 1
            return 0
        else if test $picker_status -ne 0
            return $picker_status
        end
        if test (count $profile) -ne 1
            return 0
        end
    end

    if not contains -- "$profile" $profiles
        echo "Unknown OpenCode profile: $profile" >&2
        echo "Available profiles: $profiles" >&2
        return 2
    end

    command ln -sfn -- "profiles/$profile.json" "$opencode_dir/opencode.json"
    or begin
        echo "Failed to update OpenCode profile." >&2
        return 1
    end
    echo "Current OpenCode profile set to $profile"
end
