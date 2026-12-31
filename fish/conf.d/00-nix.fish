if test -z "$__ETC_PROFILE_NIX_SOURCED"; and test -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
    source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
end

fish_add_path --global --path --move "$HOME/.local/bin"

if test -d /nix/var/nix/profiles/default/bin
    fish_add_path --global --path --move /nix/var/nix/profiles/default/bin
end

set --local profile "$HOME/.nix-profile"
if test -n "$XDG_STATE_HOME"; and test -d "$XDG_STATE_HOME/nix/profile"
    set profile "$XDG_STATE_HOME/nix/profile"
else if test -z "$XDG_STATE_HOME"; and test -d "$HOME/.local/state/nix/profile"
    set profile "$HOME/.local/state/nix/profile"
end
if test -d "$profile/bin"
    fish_add_path --global --path --move "$profile/bin"
end
