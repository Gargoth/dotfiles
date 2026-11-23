#!/usr/bin/env python3
"""
Script to create symlinks from repository directories to ~/.config/
"""

import argparse
import os
import sys
from pathlib import Path


CONFIGS = ("fish", "ghostty", "jrnl", "nvim", "tmux", "wezterm")
OPENCODE_ENTRIES = ("opencode.jsonc", "cli.json", "AGENTS.md", "plugins", "skills")


def get_available_configs(repo_path: Path) -> list[str]:
    """Get list of available configuration directories in the repository."""
    return [name for name in (*CONFIGS, "opencode") if (repo_path / name).is_dir()]


def backup_path(target_path: Path) -> Path:
    """Choose an unused sibling path for an existing target."""
    candidate = target_path.with_name(f"{target_path.name}.backup")
    suffix = 1
    while candidate.exists() or candidate.is_symlink():
        candidate = target_path.with_name(f"{target_path.name}.backup-{suffix}")
        suffix += 1
    return candidate


def create_symlink(source_dir: Path, target_dir: Path, dry_run: bool = False) -> bool:
    """Create a symlink, preserving any conflicting target as a backup."""
    target_path = target_dir
    if target_path.is_symlink() and target_path.resolve() == source_dir.resolve():
        print(f"Already linked: {target_path} -> {source_dir}")
        return True

    backup = None
    if target_path.exists() or target_path.is_symlink():
        backup = backup_path(target_path)
        if dry_run:
            print(f"Would move existing {target_path} to {backup}")
        else:
            try:
                target_path.replace(backup)
            except OSError as error:
                print(f"Failed to back up {target_path}: {error}")
                return False

    if dry_run:
        print(f"Would create symlink: {target_path} -> {source_dir}")
        return True

    try:
        target_path.parent.mkdir(parents=True, exist_ok=True)
        target_path.symlink_to(source_dir)
        print(f"Created symlink: {target_path} -> {source_dir}")
        return True
    except OSError as error:
        rollback_error = None
        if backup is not None and not target_path.exists() and not target_path.is_symlink():
            try:
                backup.replace(target_path)
            except OSError as restore_error:
                rollback_error = restore_error
        print(f"Failed to create symlink {target_path} -> {source_dir}: {error}")
        if rollback_error is not None:
            print(f"Also failed to restore backup {backup}: {rollback_error}")
        return False


def link_opencode(source: Path, target: Path, dry_run: bool = False) -> bool:
    """Link shared entries while keeping the private global config outside Git."""
    for name in OPENCODE_ENTRIES:
        if not (source / name).exists():
            print(f"Missing OpenCode source: {source / name}")
            return False

    if target.is_symlink() or (target.exists() and not target.is_dir()):
        print(f"OpenCode target must be a real directory: {target}")
        return False
    if target.resolve().is_relative_to(source.parent.resolve()):
        print(f"OpenCode target must be outside the dotfiles repository: {target}")
        return False

    private = target / "opencode.json"
    if private.is_symlink() or (private.exists() and not private.is_file()):
        print(f"OpenCode private config must be a regular file: {private}")
        return False
    if private.exists() and private.stat().st_mode & 0o077:
        print(f"OpenCode private config must not be accessible to group or others: {private}")
        print("Restrict its permissions with chmod 600, then retry.")
        return False
    if not private.exists():
        if dry_run:
            print(f"Would create private OpenCode config: {private}")
        else:
            target.mkdir(parents=True, exist_ok=True)
            fd = os.open(private, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
            with os.fdopen(fd, "w") as file:
                file.write('{}\n')
            print(f"Created private OpenCode config: {private}")

    success = True
    for name in OPENCODE_ENTRIES:
        if not create_symlink(source / name, target / name, dry_run):
            success = False
    return success


def main():
    parser = argparse.ArgumentParser(
        description="Create symlinks from repository directories to ~/.config/",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  %(prog)s nvim fish          # Create symlinks for nvim and fish configs
  %(prog)s --all              # Create symlinks for standard configs
  %(prog)s --all --dry-run    # Preview changes without modifying files
        """
    )
    
    parser.add_argument(
        'configs',
        nargs='*',
        help='Configuration directories to link. OpenCode must be selected explicitly.'
    )
    
    parser.add_argument(
        '--all',
        action='store_true',
        help='Create symlinks for standard configuration directories (excludes OpenCode)'
    )
    
    parser.add_argument(
        '--list',
        action='store_true',
        help='List available configuration directories and exit'
    )
    
    parser.add_argument(
        '--config-dir',
        default=None,
        help='Target directory for symlinks (default: $XDG_CONFIG_HOME or ~/.config)'
    )

    parser.add_argument(
        '--dry-run',
        action='store_true',
        help='Show planned changes without modifying files'
    )
    
    args = parser.parse_args()
    
    # Get the current repository path
    repo_path = Path(__file__).parent.resolve()
    xdg_config_home = os.environ.get("XDG_CONFIG_HOME")
    if not xdg_config_home:
        xdg_config_home = str(Path.home() / ".config")
    config_dir = Path(args.config_dir or xdg_config_home).expanduser().resolve()
    
    # Get available configs
    available_configs = get_available_configs(repo_path)
    
    if args.list:
        print("Available configuration directories:")
        for config in available_configs:
            suffix = " (opt-in)" if config == "opencode" else ""
            print(f"  - {config}{suffix}")
        return 0
    
    # Determine which configs to process
    configs_to_process = []
    
    if args.all:
        configs_to_process = [config for config in available_configs if config != "opencode"]
    elif not args.configs:
        print("Error: Please specify configuration directories or use --all")
        parser.print_help()
        return 1
    else:
        configs_to_process = args.configs
    
    # Validate that specified configs exist
    invalid_configs = []
    available_set = set(available_configs)
    for config in configs_to_process:
        if config not in available_set:
            invalid_configs.append(config)
    
    if invalid_configs:
        print(f"Error: The following configuration directories do not exist: {', '.join(invalid_configs)}")
        print("Available configurations:")
        for config in available_configs:
            print(f"  - {config}")
        return 1
    
    # Create symlinks
    successful = 0
    for config in configs_to_process:
        source_path = repo_path / config
        target_path = config_dir / config

        try:
            if config == "opencode":
                linked = link_opencode(source_path, target_path, args.dry_run)
            else:
                linked = create_symlink(source_path, target_path, args.dry_run)
        except OSError as error:
            print(f"Failed to prepare symlink {target_path}: {error}")
            linked = False
        if linked:
            successful += 1
    
    result = "Would create" if args.dry_run else "Created or verified"
    print(f"\n{result} {successful}/{len(configs_to_process)} configurations.")
    
    return 0 if successful == len(configs_to_process) else 1


if __name__ == "__main__":
    sys.exit(main())
