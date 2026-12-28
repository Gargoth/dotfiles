#!/usr/bin/env bash
set -Eeuo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
tmpdir=$(mktemp -d "$repo_dir/.ubuntu-setup-test.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT
mkdir "$tmpdir/bin" "$tmpdir/checkout"
cp "$repo_dir/ubuntu_setup.sh" "$repo_dir/flake.nix" "$repo_dir/home.nix" "$repo_dir/desktop.nix" "$repo_dir/flake.lock" "$tmpdir/checkout/"
# Keep the checkout comparison while pointing its expected path at the isolated fixture.
# shellcheck disable=SC2016
sed -e 's|^expected_repo="\$expected_home/repos/dotfiles"$|expected_repo="$TEST_REPO"|' \
    -e 's|^export PATH="/nix/var/nix/profiles/default/bin:\$PATH"$|:|' \
    -e 's|command -v authctl|command -v "${TEST_AUTHCTL_BIN:-authctl}"|g' \
    "$repo_dir/ubuntu_setup.sh" > "$tmpdir/checkout/ubuntu_setup_fixture.sh"

cat > "$tmpdir/bash-env" <<'EOF'
source() {
    if [[ "$1" == /etc/os-release ]]; then
        ID=${TEST_OS:-ubuntu} VERSION_ID=26.04
    elif [[ "$1" == /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
        :
    else
        builtin source "$@"
    fi
}
EOF
cat > "$tmpdir/bin/getent" <<'EOF'
#!/usr/bin/env bash
[[ "$1" == passwd && "$2" == "$TEST_UID" ]] || exit 2
printf '%s:x:%s:10000::%s:/bin/bash\n' "$TEST_ACCOUNT" "$TEST_UID" "$TEST_ACCOUNT_HOME"
EOF
cat > "$tmpdir/bin/uname" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "${TEST_ARCH:-x86_64}"
EOF
cat > "$tmpdir/bin/git" <<'EOF'
#!/usr/bin/env bash
if [[ "$3" == rev-parse ]]; then
    printf '%s\n' "$TEST_REPO"
elif [[ "$3" == ls-files && "$6" == flake.nix && "$7" == home.nix && "$8" == desktop.nix && "$9" == flake.lock ]]; then
    [[ -z "${TEST_UNTRACKED:-}" ]]
else
    exit 1
fi
EOF
cat > "$tmpdir/bin/sudo" <<'EOF'
#!/usr/bin/env bash
printf 'sudo %s\n' "$*" >> "$TEST_EFFECTS"
[[ "${TEST_ALLOW_EFFECTS:-0}" == 1 ]] || exit 1
if [[ "$2" == chsh && "${TEST_CHSH_FAIL:-0}" == 1 ]]; then exit 1; fi
if [[ "$2" == authctl && "${TEST_AUTHCTL_FAIL:-0}" == 1 ]]; then exit 1; fi
if [[ "$2" == tee ]]; then cat >/dev/null; fi
EOF
cat > "$tmpdir/bin/nix" <<'EOF'
#!/usr/bin/env bash
printf 'nix %s\n' "$*" >> "$TEST_EFFECTS"
[[ "${TEST_ALLOW_EFFECTS:-0}" == 1 ]] || exit 1
printf '%s\n' "$TEST_ACTIVATION"
EOF
cat > "$tmpdir/bin/curl" <<'EOF'
#!/usr/bin/env bash
printf 'curl %s\n' "$*" >> "$TEST_EFFECTS"
[[ "${TEST_ALLOW_EFFECTS:-0}" == 1 ]]
EOF
cat > "$tmpdir/bin/grep" <<'EOF'
#!/usr/bin/env bash
if [[ "${*: -1}" == /etc/shells ]]; then exit 1; fi
exec /usr/bin/grep "$@"
EOF
cat > "$tmpdir/bin/effect" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$0" >> "$TEST_EFFECTS"
exit 1
EOF
cat > "$tmpdir/activate" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$tmpdir/bin/"* "$tmpdir/activate"
for command in apt-get authctl; do ln -s effect "$tmpdir/bin/$command"; done

run_setup() {
    env PATH="$tmpdir/bin:/usr/bin:/bin" BASH_ENV="$tmpdir/bash-env" TEST_EFFECTS="$tmpdir/effects" \
        TEST_ACCOUNT="${TEST_ACCOUNT:-$username}" TEST_ACCOUNT_HOME="${TEST_ACCOUNT_HOME:-$expected_home}" \
        TEST_ARCH="${TEST_ARCH:-x86_64}" TEST_REPO="${TEST_REPO:-$tmpdir/checkout}" \
        TEST_UNTRACKED="${TEST_UNTRACKED:-}" TEST_UID="$EUID" \
        TEST_CHSH_FAIL="${TEST_CHSH_FAIL:-0}" TEST_AUTHCTL_FAIL="${TEST_AUTHCTL_FAIL:-0}" \
        TEST_AUTHCTL_BIN="${TEST_AUTHCTL_BIN:-authctl}" \
        HOME="${TEST_HOME:-$expected_home}" "$@" >"$tmpdir/output" 2>&1
}
check_failure() {
    local expected=$1
    shift
    if run_setup "$@"; then
        printf 'Expected setup to fail: %s\n' "$expected" >&2
        exit 1
    fi
    if ! grep -Fq "$expected" "$tmpdir/output"; then
        cat "$tmpdir/output" >&2
        printf 'Expected %s.\n' "$expected" >&2
        exit 1
    fi
    if [[ "${TEST_EXPECT_SUDO:-0}" == 1 ]]; then
        if [[ ! -f "$tmpdir/effects" ]] || [[ "$(<"$tmpdir/effects")" != 'sudo -n true' ]]; then
            printf 'Expected exactly one blocked sudo call.\n' >&2
            exit 1
        fi
        rm "$tmpdir/effects"
    elif [[ -e "$tmpdir/effects" ]]; then
        printf 'Unexpected system command called.\n' >&2
        cat "$tmpdir/effects" >&2
        exit 1
    fi
}

username=gargoth expected_home=/home/gargoth
for help_flag in -h --help; do
    if TEST_OS=debian run_setup bash "$tmpdir/checkout/ubuntu_setup_fixture.sh" "$help_flag"; then
        if ! grep -Fq 'Usage:' "$tmpdir/output" ||
            ! grep -Fq 'x86_64' "$tmpdir/output" ||
            ! grep -Fq 'ubuntu-server' "$tmpdir/output" ||
            ! grep -Fq 'ubuntu-desktop' "$tmpdir/output" ||
            ! grep -Fq 'Personal desktop configuration for gargoth' "$tmpdir/output" ||
            ! grep -Fq 'Work-laptop desktop configuration for christian.jay.rosales@canonical.com' "$tmpdir/output" ||
            grep -Fq 'Unsupported distribution' "$tmpdir/output" || [[ -e "$tmpdir/effects" ]]; then
            cat "$tmpdir/output" >&2
            printf 'Help did not exit before setup checks or effects.\n' >&2
            exit 1
        fi
    else
        cat "$tmpdir/output" >&2
        printf 'Help flag failed: %s\n' "$help_flag" >&2
        exit 1
    fi
done

if (( EUID == 0 )); then
    check_failure 'Run this script as the target user, not root.' bash "$tmpdir/checkout/ubuntu_setup.sh" ubuntu-server
elif command -v unshare >/dev/null && unshare --user --map-root-user true 2>/dev/null; then
    check_failure 'Run this script as the target user, not root.' \
        unshare --user --map-root-user bash "$tmpdir/checkout/ubuntu_setup.sh" ubuntu-server
else
    printf 'SKIP root check: unprivileged user namespaces unavailable.\n'
fi

if (( EUID != 0 )) && [[ -r /etc/os-release ]]; then
    script="$tmpdir/checkout/ubuntu_setup_fixture.sh"
    check_failure 'Usage:' bash "$script"
    check_failure 'Usage:' bash "$script" unknown
    check_failure 'Usage:' bash "$script" ubuntu extra
    TEST_OS=debian check_failure 'Unsupported distribution' bash "$script" ubuntu-server
    TEST_ARCH=aarch64 check_failure 'Unsupported architecture' bash "$script" ubuntu-server
    TEST_ACCOUNT=other check_failure 'Expected user' bash "$script" ubuntu-server
    TEST_ACCOUNT_HOME=/wrong check_failure 'Expected user' bash "$script" ubuntu-server
    TEST_HOME=/wrong check_failure 'Expected user' bash "$script" ubuntu-server
    check_failure 'Checkout must live at' bash "$tmpdir/checkout/ubuntu_setup.sh" ubuntu-server
    for input in flake.nix home.nix desktop.nix flake.lock; do
        mv "$tmpdir/checkout/$input" "$tmpdir/input-backup"
        check_failure "Cannot read $tmpdir/checkout/$input" bash "$script" ubuntu-server
        mv "$tmpdir/input-backup" "$tmpdir/checkout/$input"
        TEST_UNTRACKED="$input" check_failure 'flake.nix, home.nix, desktop.nix, and flake.lock tracked is required' bash "$script" ubuntu-server
    done

    mkdir -p "$tmpdir/xdg-state/nix/profile/bin"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$tmpdir/xdg-state/nix/profile/bin/fish"
    chmod +x "$tmpdir/xdg-state/nix/profile/bin/fish"

    for config in ubuntu-server ubuntu-desktop work; do
        case "$config" in
            ubuntu-server)
                username=gargoth expected_home=/home/gargoth desktop=false
                ;;
            ubuntu-desktop)
                username=gargoth expected_home=/home/gargoth desktop=true
                ;;
            work)
                username=christian.jay.rosales@canonical.com expected_home=/home/christian.jay.rosales@canonical.com desktop=true
                ;;
        esac
        TEST_EXPECT_SUDO=1 check_failure 'Noninteractive sudo authorization is required' bash "$script" "$config"
        for scenario in ok authctl authctl_fail no_authctl; do
            authctl_bin=authctl
            case "$scenario" in
                ok) chsh_fail=0 authctl_fail=0 expected_status=0 ;;
                authctl) chsh_fail=1 authctl_fail=0 expected_status=0 ;;
                authctl_fail) chsh_fail=1 authctl_fail=1 expected_status=1 ;;
                no_authctl) chsh_fail=1 authctl_fail=0 expected_status=1 authctl_bin=missing-authctl ;;
            esac
            status=0
            TEST_ALLOW_EFFECTS=1 TEST_CHSH_FAIL="$chsh_fail" TEST_AUTHCTL_FAIL="$authctl_fail" \
                TEST_AUTHCTL_BIN="$authctl_bin" TEST_ACTIVATION="$tmpdir" XDG_STATE_HOME="$tmpdir/xdg-state" \
                run_setup bash "$script" "$config" || status=$?
            if [[ "$status" != "$expected_status" ]]; then
                cat "$tmpdir/output" >&2
                printf 'Unexpected result for %s scenario %s (status %s).\n' "$config" "$scenario" "$status" >&2
                exit 1
            fi
            if [[ -x "$expected_home/.nix-profile/bin/fish" ]]; then
                fish_path="$expected_home/.nix-profile/bin/fish"
            else
                fish_path="$tmpdir/xdg-state/nix/profile/bin/fish"
            fi
            if ! grep -Fxq "nix build --no-link --print-out-paths $tmpdir/checkout#homeConfigurations.$config.activationPackage" "$tmpdir/effects"; then
                printf 'Incorrect Home Manager target for %s.\n' "$config" >&2
                cat "$tmpdir/effects" >&2
                exit 1
            fi
            if [[ "$desktop" == true ]]; then
                if ! awk '
                    /nickh-archive-keyring\.deb -o / { k = NR }
                    /^sudo -n dpkg -i / { d = NR }
                    /noctalia-resolute\.sources -o / { s = NR }
                    /sudo -n install -m 0644 .*noctalia-resolute\.sources/ { p = NR }
                    /apt-get update -y/ { u = NR }
                    /apt-get install -y noctalia umbriel xdg-desktop-portal-umbriel/ { i = NR }
                    END { exit !(k && d && s && p && u && i && k < d && d < s && s < p && p < u && u < i) }
                ' "$tmpdir/effects"; then
                    printf 'Missing or misordered Noctalia APT setup for desktop target %s.\n' "$config" >&2
                    cat "$tmpdir/effects" >&2
                    exit 1
                fi
            elif grep -Eq 'noctalia|umbriel|dpkg' "$tmpdir/effects"; then
                printf 'Server target %s installed desktop packages.\n' "$config" >&2
                cat "$tmpdir/effects" >&2
                exit 1
            fi
            if [[ "$(grep -Ec '^sudo -n chsh ' "$tmpdir/effects")" != 1 ]]; then
                printf 'Expected one chsh call for %s.\n' "$config" >&2
                cat "$tmpdir/effects" >&2
                exit 1
            fi
            case "$scenario" in
                ok)
                    if [[ "$(tail -n 2 "$tmpdir/effects")" != "$(printf '%s\n%s' 'sudo -n tee -a /etc/shells' "sudo -n chsh -s $fish_path $username")" ]] ||
                        grep -Eq '^sudo -n authctl ' "$tmpdir/effects" ||
                        ! grep -Fq 'Setup complete.' "$tmpdir/output"; then
                        printf 'Incorrect shell switch for %s.\n' "$config" >&2
                        cat "$tmpdir/effects" >&2
                        exit 1
                    fi
                    ;;
                authctl)
                    if ! grep -Fxq "sudo -n authctl user set-shell $username $fish_path" "$tmpdir/effects" ||
                        ! grep -Fq 'Setup complete.' "$tmpdir/output" ||
                        grep -Fq 'Could not change the login shell' "$tmpdir/output"; then
                        printf 'Missing or misleading authctl fallback for %s.\n' "$config" >&2
                        cat "$tmpdir/effects" >&2
                        exit 1
                    fi
                    ;;
                authctl_fail)
                    if ! grep -Fxq "sudo -n authctl user set-shell $username $fish_path" "$tmpdir/effects" ||
                        ! grep -Fq 'Could not change the login shell; it may be unchanged.' "$tmpdir/output" ||
                        ! grep -Fq "sudo authctl user set-shell $username $fish_path" "$tmpdir/output" ||
                        ! grep -Fq 'Home Manager has already been activated.' "$tmpdir/output" ||
                        grep -Fq 'Setup complete.' "$tmpdir/output"; then
                        printf 'Missing or misleading shell failure guidance for %s.\n' "$config" >&2
                        cat "$tmpdir/output" >&2
                        exit 1
                    fi
                    ;;
                no_authctl)
                    if grep -Eq '^sudo -n authctl ' "$tmpdir/effects" ||
                        ! grep -Fq 'Could not change the login shell; it may be unchanged.' "$tmpdir/output" ||
                        ! grep -Fq 'Change it manually with chsh or your account provider.' "$tmpdir/output" ||
                        grep -Fq 'sudo authctl user set-shell' "$tmpdir/output" ||
                        grep -Fq 'Setup complete.' "$tmpdir/output"; then
                        printf 'Missing or misleading no-authctl failure guidance for %s.\n' "$config" >&2
                        cat "$tmpdir/output" >&2
                        exit 1
                    fi
                    ;;
            esac
            rm "$tmpdir/effects"
        done
    done

    username=gargoth expected_home=/home/gargoth-missing-fish
    sed '/ubuntu-server = mkHome {/,/};/s|homeDirectory = "/home/gargoth";|homeDirectory = "/home/gargoth-missing-fish";|' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    status=0
    TEST_ALLOW_EFFECTS=1 TEST_ACTIVATION="$tmpdir" XDG_STATE_HOME="$tmpdir/missing-xdg-state" \
        run_setup bash "$script" ubuntu-server || status=$?
    if [[ "$status" == 0 ]] ||
        ! grep -Fq 'Fish binary not found or not executable' "$tmpdir/output" ||
        grep -Eq '^sudo -n (tee|chsh|authctl) ' "$tmpdir/effects"; then
        cat "$tmpdir/output" >&2
        cat "$tmpdir/effects" >&2
        printf 'Missing Fish guard did not fail before editing /etc/shells or calling chsh/authctl.\n' >&2
        exit 1
    fi
    rm "$tmpdir/effects"
    cp "$repo_dir/flake.nix" "$tmpdir/checkout/flake.nix"

    username=gargoth expected_home=/home/gargoth
    sed '/ubuntu-server = mkHome {/,/};/s/username = "gargoth";/username = "other";/' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'Expected user' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/,/};/s|homeDirectory = "/home/gargoth";|homeDirectory = "/home/other";|' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'Expected user' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/,/};/s/system = "x86_64-linux";/system = "aarch64-linux";/' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'Unsupported architecture' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/,/};/d' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/p' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/,/};/s/"gargoth"/builtins.getEnv "USER"/' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/,/};/s/"gargoth"/"gargo th"/' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/a\          system = "x86_64-linux";' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/a\          unknown = "value";' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/,/};/c\        ubuntu-server = mkHome "x86_64-linux" "gargoth" "/home/gargoth" "personal";' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu-server
    sed '/ubuntu-server = mkHome {/,/};/s/};/}/' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu-server
    sed '/mac = mkHome {/,/};/s/system = "aarch64-darwin";/system = builtins.currentSystem;/' \
        "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    TEST_EXPECT_SUDO=1 check_failure 'Noninteractive sudo authorization is required' bash "$script" ubuntu-server
    sed 's/nixos-unstable/nixos-unstable-small/' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    TEST_EXPECT_SUDO=1 check_failure 'Noninteractive sudo authorization is required' bash "$script" ubuntu-server
    username=christian.jay.rosales@canonical.com expected_home=/home/christian.jay.rosales@canonical.com
    sed '/work = mkHome {/p' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" work
    cp "$repo_dir/flake.nix" "$tmpdir/checkout/flake.nix"
else
    printf 'SKIP preflight checks: non-root and a readable /etc/os-release required.\n'
fi

nix_bin=$(command -v nix || true)
if [[ -z "$nix_bin" && -x /nix/var/nix/profiles/default/bin/nix ]]; then
    nix_bin=/nix/var/nix/profiles/default/bin/nix
fi
if [[ -n "$nix_bin" ]]; then
    nix_eval() {
        env HOME="$tmpdir" XDG_CACHE_HOME="$tmpdir/cache" NIX_STATE_DIR="$tmpdir/nix-state" \
            "$nix_bin" --offline --extra-experimental-features nix-command --store dummy:// eval --raw \
            --file "$tmpdir/checkout/flake.nix" \
            --apply "f: let o = f.outputs { nixpkgs = { legacyPackages = { x86_64-linux = \"linux\"; aarch64-darwin = \"darwin\"; }; lib = { optional = cond: x: if cond then [ x ] else [ ]; }; }; home-manager.lib.homeManagerConfiguration = x: x; }; in $1"
    }
    if [[ "$(nix_eval 'builtins.concatStringsSep "," (builtins.attrNames o.homeConfigurations)')" != 'mac,ubuntu-desktop,ubuntu-server,work' ]]; then
        printf 'Unexpected flake output names.\n' >&2
        exit 1
    fi
    for expected in 'ubuntu-server:linux:gargoth:/home/gargoth:2' 'ubuntu-desktop:linux:gargoth:/home/gargoth:3' 'work:linux:christian.jay.rosales@canonical.com:/home/christian.jay.rosales@canonical.com:3' 'mac:darwin:gargoth:/Users/gargoth:2'; do
        IFS=: read -r config system account home _ <<< "$expected"
        actual=$(nix_eval "let c = o.homeConfigurations.$config; h = (builtins.elemAt c.modules 1).home; in builtins.concatStringsSep \":\" [ \"$config\" c.pkgs h.username h.homeDirectory (toString (builtins.length c.modules)) ]")
        if [[ "$actual" != "$expected" ]]; then
            printf 'Unexpected flake target: %s\n' "$actual" >&2
            exit 1
        fi
    done

    nix_real() {
        env HOME="$tmpdir" XDG_CACHE_HOME="$tmpdir/cache" \
            "$nix_bin" --offline --extra-experimental-features 'nix-command flakes' "$@"
    }
    if nix_real flake metadata --no-write-lock-file --no-update-lock-file "$repo_dir" >"$tmpdir/metadata" 2>&1; then
        for expected in \
            'ubuntu-server:x86_64-linux:gargoth:/home/gargoth:false' \
            'ubuntu-desktop:x86_64-linux:gargoth:/home/gargoth:true' \
            'work:x86_64-linux:christian.jay.rosales@canonical.com:/home/christian.jay.rosales@canonical.com:true' \
            'mac:aarch64-darwin:gargoth:/Users/gargoth:false'; do
            IFS=: read -r config system account home desktop <<< "$expected"
            for pair in "pkgs.stdenv.hostPlatform.system:$system" "config.home.username:$account" "config.home.homeDirectory:$home"; do
                attribute=${pair%%:*}
                value=${pair#*:}
                if ! actual=$(nix_real eval --no-write-lock-file --no-update-lock-file --raw "$repo_dir#homeConfigurations.$config.$attribute"); then
                    printf 'Could not evaluate Home Manager %s for %s.\n' "$attribute" "$config" >&2
                    exit 1
                fi
                if [[ "$actual" != "$value" ]]; then
                    printf 'Unexpected Home Manager %s for %s: %s\n' "$attribute" "$config" "$actual" >&2
                    exit 1
                fi
            done
            if ! actual=$(nix_real eval --no-write-lock-file --no-update-lock-file --raw \
                --apply 'c: if builtins.hasAttr "umbriel/config.toml" c.config.xdg.configFile then "true" else "false"' \
                "$repo_dir#homeConfigurations.$config"); then
                printf 'Could not evaluate Umbriel config link for %s.\n' "$config" >&2
                exit 1
            fi
            if [[ "$actual" != "$desktop" ]]; then
                printf 'Unexpected Umbriel config link for %s: %s\n' "$config" "$actual" >&2
                exit 1
            fi
        done
        printf 'Actual Home Manager options checked offline for mac, ubuntu-desktop, ubuntu-server, and work.\n'
    else
        printf 'SKIP actual Home Manager evaluation: flake metadata unavailable offline (pinned inputs may be missing).\n'
    fi
else
    printf 'SKIP offline flake and actual Home Manager checks: Nix unavailable.\n'
fi

printf 'Ubuntu setup guard checks passed.\n'
