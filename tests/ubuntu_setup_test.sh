#!/usr/bin/env bash
set -Eeuo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
tmpdir=$(mktemp -d "$repo_dir/.ubuntu-setup-test.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT
mkdir "$tmpdir/bin" "$tmpdir/checkout"
cp "$repo_dir/ubuntu_setup.sh" "$repo_dir/flake.nix" "$repo_dir/home.nix" "$repo_dir/flake.lock" "$tmpdir/checkout/"
# Keep the checkout comparison while pointing its expected path at the isolated fixture.
# shellcheck disable=SC2016
sed -e 's|^expected_repo="\$expected_home/repos/dotfiles"$|expected_repo="$TEST_REPO"|' \
    -e 's|^export PATH="/nix/var/nix/profiles/default/bin:\$PATH"$|:|' \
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
elif [[ "$3" == ls-files && "$6" == flake.nix && "$7" == home.nix && "$8" == flake.lock ]]; then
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
            ! grep -Fq 'Personal Ubuntu configuration for gargoth' "$tmpdir/output" ||
            ! grep -Fq 'Work-laptop configuration for christian.jay.rosales@canonical.com' "$tmpdir/output" ||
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
    check_failure 'Run this script as the target user, not root.' bash "$tmpdir/checkout/ubuntu_setup.sh" ubuntu
elif command -v unshare >/dev/null && unshare --user --map-root-user true 2>/dev/null; then
    check_failure 'Run this script as the target user, not root.' \
        unshare --user --map-root-user bash "$tmpdir/checkout/ubuntu_setup.sh" ubuntu
else
    printf 'SKIP root check: unprivileged user namespaces unavailable.\n'
fi

if (( EUID != 0 )) && [[ -r /etc/os-release ]]; then
    script="$tmpdir/checkout/ubuntu_setup_fixture.sh"
    check_failure 'Usage:' bash "$script"
    check_failure 'Usage:' bash "$script" unknown
    check_failure 'Usage:' bash "$script" ubuntu extra
    TEST_OS=debian check_failure 'Unsupported distribution' bash "$script" ubuntu
    TEST_ARCH=aarch64 check_failure 'Unsupported architecture' bash "$script" ubuntu
    TEST_ACCOUNT=other check_failure 'Expected user' bash "$script" ubuntu
    TEST_ACCOUNT_HOME=/wrong check_failure 'Expected user' bash "$script" ubuntu
    TEST_HOME=/wrong check_failure 'Expected user' bash "$script" ubuntu
    check_failure 'Checkout must live at' bash "$tmpdir/checkout/ubuntu_setup.sh" ubuntu
    for input in flake.nix home.nix flake.lock; do
        mv "$tmpdir/checkout/$input" "$tmpdir/input-backup"
        check_failure "Cannot read $tmpdir/checkout/$input" bash "$script" ubuntu
        mv "$tmpdir/input-backup" "$tmpdir/checkout/$input"
        TEST_UNTRACKED="$input" check_failure 'flake.nix, home.nix, and flake.lock tracked is required' bash "$script" ubuntu
    done

    mkdir -p "$tmpdir/xdg-state/nix/profile/bin"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$tmpdir/xdg-state/nix/profile/bin/fish"
    chmod +x "$tmpdir/xdg-state/nix/profile/bin/fish"

    for config in ubuntu work; do
        if [[ "$config" == ubuntu ]]; then
            username=gargoth expected_home=/home/gargoth
        else
            username=christian.jay.rosales@canonical.com expected_home=/home/christian.jay.rosales@canonical.com
        fi
        TEST_EXPECT_SUDO=1 check_failure 'Noninteractive sudo authorization is required' bash "$script" "$config"
        for chsh_fail in 0 1; do
            status=0
            TEST_ALLOW_EFFECTS=1 TEST_CHSH_FAIL="$chsh_fail" TEST_ACTIVATION="$tmpdir" \
                XDG_STATE_HOME="$tmpdir/xdg-state" \
                run_setup bash "$script" "$config" || status=$?
            if [[ "$chsh_fail" == 0 && "$status" != 0 ]] || [[ "$chsh_fail" == 1 && "$status" == 0 ]]; then
                cat "$tmpdir/output" >&2
                printf 'Unexpected result for simulated chsh failure=%s.\n' "$chsh_fail" >&2
                exit 1
            fi
            if [[ -x "$expected_home/.nix-profile/bin/fish" ]]; then
                fish_path="$expected_home/.nix-profile/bin/fish"
            else
                fish_path="$tmpdir/xdg-state/nix/profile/bin/fish"
            fi
            if ! grep -Fxq "nix build --no-link --print-out-paths $tmpdir/checkout#homeConfigurations.$config.activationPackage" "$tmpdir/effects" ||
                [[ "$(tail -n 2 "$tmpdir/effects")" != "$(printf '%s\n%s' 'sudo -n tee -a /etc/shells' "sudo -n chsh -s $fish_path $username")" ]] ||
                [[ "$(grep -Ec '^sudo -n (authctl|chsh) ' "$tmpdir/effects")" != 1 ]]; then
                printf 'Incorrect target, shell registration or switch.\n' >&2
                cat "$tmpdir/effects" >&2
                exit 1
            fi
            if [[ "$chsh_fail" == 1 ]] && {
                ! grep -Fq 'Could not change the login shell; it may be unchanged.' "$tmpdir/output" ||
                ! grep -Fq "sudo authctl user set-shell $username $fish_path" "$tmpdir/output" ||
                ! grep -Fq 'Home Manager has already been activated.' "$tmpdir/output" ||
                grep -Fq 'Setup complete.' "$tmpdir/output"
            }; then
                cat "$tmpdir/output" >&2
                printf 'Missing or misleading chsh failure guidance.\n' >&2
                exit 1
            fi
            rm "$tmpdir/effects"
        done
    done

    username=gargoth expected_home=/home/gargoth-missing-fish
    sed 's|"gargoth" "/home/gargoth";|"gargoth" "/home/gargoth-missing-fish";|' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    status=0
    TEST_ALLOW_EFFECTS=1 TEST_ACTIVATION="$tmpdir" XDG_STATE_HOME="$tmpdir/missing-xdg-state" \
        run_setup bash "$script" ubuntu || status=$?
    if [[ "$status" == 0 ]] ||
        ! grep -Fq 'Fish binary not found or not executable' "$tmpdir/output" ||
        grep -Eq '^sudo -n (tee|chsh) ' "$tmpdir/effects"; then
        cat "$tmpdir/output" >&2
        cat "$tmpdir/effects" >&2
        printf 'Missing Fish guard did not fail before editing /etc/shells or calling chsh.\n' >&2
        exit 1
    fi
    rm "$tmpdir/effects"
    cp "$repo_dir/flake.nix" "$tmpdir/checkout/flake.nix"

    username=gargoth expected_home=/home/gargoth
    sed 's/"gargoth" "\/home\/gargoth";/"other" "\/home\/gargoth";/' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'Expected user' bash "$script" ubuntu
    sed 's|"gargoth" "/home/gargoth";|"gargoth" "/home/other";|' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'Expected user' bash "$script" ubuntu
    sed '/ubuntu = mkHome/s/x86_64-linux/aarch64-linux/' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'Unsupported architecture' bash "$script" ubuntu
    sed '/ubuntu = mkHome/d' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu
    sed '/ubuntu = mkHome/p' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu
    sed '/ubuntu = mkHome/s/"gargoth"/builtins.getEnv "USER"/' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu
    sed '/ubuntu = mkHome/s/gargoth/gargo\x00th/' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    check_failure 'missing, ambiguous, or unsupported format' bash "$script" ubuntu
    sed 's/mac = mkHome/mac = (mkHome/; s|"/Users/gargoth";|"/Users/gargoth");|' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    TEST_EXPECT_SUDO=1 check_failure 'Noninteractive sudo authorization is required' bash "$script" ubuntu
    sed 's/nixos-unstable/nixos-unstable-small/' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
    TEST_EXPECT_SUDO=1 check_failure 'Noninteractive sudo authorization is required' bash "$script" ubuntu
    username=christian.jay.rosales@canonical.com expected_home=/home/christian.jay.rosales@canonical.com
    sed '/work = mkHome/p' "$repo_dir/flake.nix" > "$tmpdir/checkout/flake.nix"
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
            --apply "f: let o = f.outputs { nixpkgs.legacyPackages = { x86_64-linux = \"linux\"; aarch64-darwin = \"darwin\"; }; home-manager.lib.homeManagerConfiguration = x: x; }; in $1"
    }
    if [[ "$(nix_eval 'builtins.concatStringsSep "," (builtins.attrNames o.homeConfigurations)')" != 'mac,ubuntu,work' ]]; then
        printf 'Unexpected flake output names.\n' >&2
        exit 1
    fi
    for expected in 'ubuntu:linux:gargoth:/home/gargoth' 'work:linux:christian.jay.rosales@canonical.com:/home/christian.jay.rosales@canonical.com' 'mac:darwin:gargoth:/Users/gargoth'; do
        config=${expected%%:*}
        actual=$(nix_eval "let c = o.homeConfigurations.$config; h = (builtins.elemAt c.modules 1).home; in builtins.concatStringsSep \":\" [ \"$config\" c.pkgs h.username h.homeDirectory ]")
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
        for expected in 'ubuntu:x86_64-linux:gargoth:/home/gargoth' 'work:x86_64-linux:christian.jay.rosales@canonical.com:/home/christian.jay.rosales@canonical.com' 'mac:aarch64-darwin:gargoth:/Users/gargoth'; do
            IFS=: read -r config system account home <<< "$expected"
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
        done
        printf 'Actual Home Manager options checked offline for mac, ubuntu, and work.\n'
    else
        printf 'SKIP actual Home Manager evaluation: flake metadata unavailable offline (pinned inputs may be missing).\n'
    fi
else
    printf 'SKIP offline flake and actual Home Manager checks: Nix unavailable.\n'
fi

printf 'Ubuntu setup guard checks passed.\n'
