{ config, pkgs, lib, ... }:
let
  dotfiles = "${config.home.homeDirectory}/repos/dotfiles";
  link = name: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${name}";
  opencodeModelFile =
    if config.home.username == "christian.jay.rosales@canonical.com"
    then "opencode/machines/work.json"
    else "opencode/machines/personal.json";
  configDirs = [ "fish" "ghostty" "nvim" "tmux" "tuicr" ];
  opencodeEntries = [
    "opencode.jsonc"
    "cli.json"
    "AGENTS.md"
    "plugins"
    "skills"
    "agents"
    "commands"
    "dream.py"
    "memory.md"
    "tui.jsonc"
    "herdr-tui-session.js"
    "herdr-opencode"
  ];
in
{
  home.stateVersion = "25.11";
  home.backupFileExtension = "hm-backup";
  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    git
    gh
    herdr
    tuicr
    ripgrep
    fd
    fzf
    tmux
    atuin
    eza
    fastfetch
    tealdeer
    yazi
    delta
    poppler-utils
    curl
    unzip
    aria2
    python3
    uv
    pipx
    bun
    nodejs
    pnpm
    mise
    neovim
    go
    bat
    jq
    dust
    bottom
    fx
    glow
    wget
    xh
    watch
    fish
    tree-sitter
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    gcc
    gnumake
    cargo
    rustc
  ];

  xdg.configFile = lib.genAttrs configDirs (name: {
    source = link name;
  }) // {
    "herdr/config.toml".source = link "herdr/config.toml";
    "herdr/scripts".source = link "herdr/scripts";
    "opencode/opencode.json".source = link opencodeModelFile;
    "tmux-plugins.conf".text = lib.concatMapStrings
      (plugin: ''run-shell "${plugin.rtp}"'' + "\n")
      (with pkgs.tmuxPlugins; [ sensible pain-control yank ]);
  } // lib.listToAttrs (map (name: {
    name = "opencode/${name}";
    value.source = link "opencode/${name}";
  }) opencodeEntries);
}
