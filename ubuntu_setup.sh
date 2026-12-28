#!/usr/bin/env bash
set -Eeuo pipefail
# shellcheck disable=SC2154
trap 'status=$?; printf "Setup failed at line %s: %s (exit %s)\n" "$LINENO" "$BASH_COMMAND" "$status" >&2; exit "$status"' ERR

usage() {
    cat <<EOF
Usage: ${0##*/} {ubuntu-server|ubuntu-desktop|work}

Set up Ubuntu 26.04 on x86_64 for a configured Home Manager account:
  ubuntu-server   Server configuration for gargoth (no desktop packages)
  ubuntu-desktop  Personal desktop configuration for gargoth
  work            Work-laptop desktop configuration for christian.jay.rosales@canonical.com

Run as the target user from ~/repos/dotfiles. Setup upgrades Ubuntu, installs
DMS/Niri on desktop targets, activates Home Manager, and attempts to set Fish
as the login shell. It requires sudo authorization already available without a
prompt (run 'sudo -v' first).
EOF
}

if (( $# == 1 )) && [[ "$1" == -h || "$1" == --help ]]; then
    usage
    exit 0
fi

# Do not allow this script or its child installers to read from a terminal.
exec </dev/null

header() {
    if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
        printf '\033[1;35m%s\033[0m\n' "$1"
    else
        printf '%s\n' "$1"
    fi
}

if (( EUID == 0 )); then
    printf 'Run this script as the target user, not root.\n' >&2
    exit 1
fi

if (( $# != 1 )) || [[ "$1" != ubuntu-server && "$1" != ubuntu-desktop && "$1" != work ]]; then
    printf 'Usage: %s {ubuntu-server|ubuntu-desktop|work}\n' "$0" >&2
    exit 1
fi
hm_config=$1

if [[ ! -r /etc/os-release ]]; then
    printf 'Cannot identify operating system: /etc/os-release is unavailable.\n' >&2
    exit 1
fi
# shellcheck source=/dev/null
source /etc/os-release
if [[ "${ID:-}" != ubuntu || "${VERSION_ID:-}" != 26.04 ]]; then
    printf 'Unsupported distribution: expected Ubuntu 26.04, found %s %s.\n' \
        "${ID:-unknown}" "${VERSION_ID:-unknown}" >&2
    exit 1
fi

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
for input in flake.nix home.nix desktop.nix flake.lock; do
    if [[ ! -f "$repo_dir/$input" || ! -r "$repo_dir/$input" ]]; then
        printf 'Cannot read %s/%s.\n' "$repo_dir" "$input" >&2
        exit 1
    fi
done

# Parse one multi-line literal mkHome block without requiring Nix during preflight.
# shortcut: fields inside each block must use one-liner literals; update this parser if the format changes.
entry_pattern="^[[:space:]]*${hm_config}[[:space:]]*=[[:space:]]*mkHome[[:space:]]*\{[[:space:]]*$"
declarations=0
entry_found=false
in_entry=false
entry_valid=true
entry_system=""
entry_user=""
entry_home=""
entry_profile=""
entry_desktop=false
seen_system=false
seen_user=false
seen_home=false
seen_profile=false
seen_desktop=false
while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" =~ ^[[:space:]]*${hm_config}[[:space:]]*= ]]; then
        declarations=$((declarations + 1))
        if (( declarations == 1 )) && [[ "$line" =~ $entry_pattern ]]; then
            in_entry=true
        fi
        continue
    fi
    if [[ "$in_entry" != true ]]; then
        continue
    fi
    if [[ "$line" =~ ^[[:space:]]*'};'[[:space:]]*$ ]]; then
        in_entry=false
        entry_found=true
        continue
    fi
    if [[ "$line" =~ ^[[:space:]]*$ ]]; then
        continue
    fi
    if [[ "$line" =~ ^[[:space:]]*([A-Za-z][A-Za-z0-9_]*)[[:space:]]*=[[:space:]]*\"([^\"]*)\"[[:space:]]*\;[[:space:]]*$ ]]; then
        key=${BASH_REMATCH[1]}
        value=${BASH_REMATCH[2]}
        case "$key" in
            system)
                if [[ "$seen_system" == true ]]; then entry_valid=false; else seen_system=true; entry_system=$value; fi
                ;;
            username)
                if [[ "$seen_user" == true ]]; then entry_valid=false; else seen_user=true; entry_user=$value; fi
                ;;
            homeDirectory)
                if [[ "$seen_home" == true ]]; then entry_valid=false; else seen_home=true; entry_home=$value; fi
                ;;
            opencodeDefaultProfile)
                if [[ "$seen_profile" == true ]]; then entry_valid=false; else seen_profile=true; entry_profile=$value; fi
                ;;
            *)
                entry_valid=false
                ;;
        esac
    elif [[ "$line" =~ ^[[:space:]]*desktop[[:space:]]*=[[:space:]]*(true|false)[[:space:]]*\;[[:space:]]*$ ]]; then
        if [[ "$seen_desktop" == true ]]; then
            entry_valid=false
        else
            seen_desktop=true
            entry_desktop=${BASH_REMATCH[1]}
        fi
    else
        entry_valid=false
    fi
done < "$repo_dir/flake.nix"

if [[ "$declarations" != 1 ]] || [[ "$in_entry" == true ]] || [[ "$entry_found" != true ]] || [[ "$entry_valid" != true ]] ||
    [[ "$seen_system" != true ]] || [[ "$seen_user" != true ]] || [[ "$seen_home" != true ]] || [[ "$seen_profile" != true ]] ||
    [[ ! "$entry_system" =~ ^[a-z0-9_+-]+$ ]] ||
    [[ ! "$entry_user" =~ ^[a-z_][a-z0-9_.@-]*[$]?$ ]] ||
    [[ ! "$entry_home" =~ ^/home/[a-z_][a-z0-9_.@-]*[$]?$ ]] ||
    [[ ! "$entry_profile" =~ ^[a-zA-Z0-9_./-]+$ ]]; then
    printf 'Expected exactly one multi-line literal mkHome block for %s in flake.nix; missing, ambiguous, or unsupported format.\n' "$hm_config" >&2
    exit 1
fi
selected_system=$entry_system
ubuntu_user=$entry_user
expected_home=$entry_home
desktop=$entry_desktop
if [[ "$selected_system" != x86_64-linux || "$(uname -m)" != x86_64 ]]; then
    printf 'Unsupported architecture: flake target %s, host %s.\n' "$selected_system" "$(uname -m)" >&2
    exit 1
fi
if ! account=$(getent passwd "$EUID"); then
    printf 'Cannot look up the current user in the account database.\n' >&2
    exit 1
fi
IFS=: read -r account_user _ _ _ _ account_home _ <<< "$account"
if [[ "$account_user" != "$ubuntu_user" || "$account_home" != "$expected_home" || "${HOME:-}" != "$expected_home" ]]; then
    printf 'Expected user %s with account home and HOME set to %s; found user %s, account home %s, HOME %s.\n' \
        "$ubuntu_user" "$expected_home" "$account_user" "$account_home" "${HOME:-unset}" >&2
    exit 1
fi
expected_repo="$expected_home/repos/dotfiles"
if [[ "$repo_dir" != "$expected_repo" ]]; then
    printf 'Checkout must live at %s; found %s. Move it or update home.nix, desktop.nix, and this check.\n' \
        "$expected_repo" "$repo_dir" >&2
    exit 1
fi
tracked_inputs=(flake.nix home.nix desktop.nix flake.lock)
if [[ "$hm_config" == work ]]; then
    if [[ ! -f "$repo_dir/dms/pam/dankshell" || ! -r "$repo_dir/dms/pam/dankshell" ]]; then
        printf 'Cannot read %s/dms/pam/dankshell.\n' "$repo_dir" >&2
        exit 1
    fi
    tracked_inputs+=(dms/pam/dankshell)
fi
if ! command -v git >/dev/null ||
    [[ "$(git -C "$repo_dir" rev-parse --show-toplevel 2>/dev/null)" != "$repo_dir" ]] ||
    ! git -C "$repo_dir" ls-files --error-unmatch -- "${tracked_inputs[@]}" >/dev/null 2>&1; then
    printf 'A Git checkout with the required setup files tracked is required: %s.\n' "${tracked_inputs[*]}" >&2
    exit 1
fi

# Fallback terminal type to fix Ghostty terminfo errors on Ubuntu
export TERM=xterm-256color

header 'Starting system setup'

# Require sudo authorization that is already available without prompting.
if ! sudo -n true; then
    printf 'Noninteractive sudo authorization is required. Authenticate with sudo before running this script.\n' >&2
    exit 1
fi

apt_options=(
    -o Dpkg::Options::=--force-confdef
    -o Dpkg::Options::=--force-confold
)
apt_get() {
    sudo -n env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a \
        apt-get "$@" "${apt_options[@]}"
}

header 'Upgrading system and installing bootstrap packages...'
apt_get update -y
apt_get install -y ca-certificates curl
apt_get full-upgrade -y

header 'Installing Nix...'
if [[ ! -x /nix/var/nix/profiles/default/bin/nix ]]; then
    curl -fsSL https://install.determinate.systems/nix | sh -s -- install --no-confirm
fi
export PATH="/nix/var/nix/profiles/default/bin:$PATH"
# shellcheck source=/dev/null
source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

if [[ "$desktop" == true ]]; then
    header 'Installing DMS and Niri...'
    apt_get install -y software-properties-common
    sudo -n env DEBIAN_FRONTEND=noninteractive \
        add-apt-repository -y -n ppa:duxlabs/dux-repo
    sudo -n env DEBIAN_FRONTEND=noninteractive \
        add-apt-repository -y -n ppa:duxlabs/dms
    apt_get update -y
    apt_get install -y dms niri ghostty

    niri_dir="${XDG_CONFIG_HOME:-$HOME/.config}/niri"
    if [[ ! -e "$niri_dir/config.kdl" && ! -L "$niri_dir/config.kdl" && ! -e "$niri_dir/dms" && ! -L "$niri_dir/dms" ]]; then
        header 'Seeding DMS Niri configuration...'
        TERMINAL=ghostty dms setup headless --compositor niri --skip-existing --no-systemd
        rm -f "$niri_dir/config.kdl"
    else
        printf 'Skipping DMS Niri setup; existing config found under %s.\n' "$niri_dir"
    fi

    if [[ "$hm_config" == work ]]; then
        header 'Installing authd lock PAM service...'
        if ! dms auth validate --path "$repo_dir/dms/pam/dankshell"; then
            printf 'Refusing to replace /etc/pam.d/dankshell: %s/dms/pam/dankshell failed validation.\n' "$repo_dir" >&2
            exit 1
        fi
        sudo -n install -o root -g root -m 0644 "$repo_dir/dms/pam/dankshell" /etc/pam.d/dankshell
    fi
fi

header 'Activating Home Manager...'
activation=$(nix build --no-link --print-out-paths "$repo_dir#homeConfigurations.$hm_config.activationPackage")
"$activation/activate"

header 'Changing default shell to Fish...'
fish_path="$HOME/.nix-profile/bin/fish"
if [[ ! -x "$fish_path" ]]; then
    xdg_fish_path="${XDG_STATE_HOME:-$HOME/.local/state}/nix/profile/bin/fish"
    if [[ -x "$xdg_fish_path" ]]; then
        fish_path="$xdg_fish_path"
    fi
fi
if [[ ! -x "$fish_path" ]]; then
    printf 'Fish binary not found or not executable at %s or %s.\n' \
        "$HOME/.nix-profile/bin/fish" "${XDG_STATE_HOME:-$HOME/.local/state}/nix/profile/bin/fish" >&2
    exit 1
fi
if ! grep -qxF "$fish_path" /etc/shells; then
    printf '%s\n' "$fish_path" | sudo -n tee -a /etc/shells >/dev/null
fi
if ! sudo -n chsh -s "$fish_path" "$ubuntu_user"; then
    printf 'chsh failed; trying authctl for an authd-managed account...\n'
    if ! command -v authctl >/dev/null 2>&1; then
        printf 'Could not change the login shell; it may be unchanged. Verify it with getent passwd %q.\n' "$ubuntu_user" >&2
        printf 'Home Manager has already been activated. Change it manually with chsh or your account provider.\n' >&2
        exit 1
    fi
    if ! sudo -n authctl user set-shell "$ubuntu_user" "$fish_path"; then
        printf 'Could not change the login shell; it may be unchanged. Verify it with getent passwd %q.\n' "$ubuntu_user" >&2
        printf 'Home Manager has already been activated. For an authd-managed account, set it manually with:\n' >&2
        printf '  sudo authctl user set-shell %q %q\n' "$ubuntu_user" "$fish_path" >&2
        exit 1
    fi
fi

header 'Setup complete. Log out and back in, or restart your terminal, to use Fish.'
header 'Reminder: authenticate with GitHub'
printf '  1. gh auth login\n  2. gh auth setup-git\n'
