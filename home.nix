{ config, pkgs, lib, opencodeDefaultProfile, ... }:
let
  dotfiles = "${config.home.homeDirectory}/repos/dotfiles";
  link = name: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${name}";
  configDirs = [ "fish" "ghostty" "nvim" "tmux" "tuicr" ];
  opencodeEntries = [
    "opencode.jsonc"
    "cli.json"
    "AGENTS.md"
    "plugins"
    "skills"
    "agents"
    "commands"
    "tui.jsonc"
    "herdr-tui-session.js"
    "herdr-opencode"
    "profiles"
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
    gum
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
    wl-clipboard
    xclip
  ];

  xdg.configFile = lib.genAttrs configDirs (name: {
    source = link name;
  }) // {
    "herdr/config.toml".source = link "herdr/config.toml";
    "herdr/scripts".source = link "herdr/scripts";
    "tmux-plugins.conf".text = lib.concatMapStrings
      (plugin: ''run-shell "${plugin.rtp}"'' + "\n")
      (with pkgs.tmuxPlugins; [ sensible pain-control yank ]);
  } // lib.listToAttrs (map (name: {
    name = "opencode/${name}";
    value.source = link "opencode/${name}";
  }) opencodeEntries);

  home.activation.opencodeProfile = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    opencode_config="${config.xdg.configHome}/opencode/opencode.json"
    if [ ! -e "$opencode_config" ]; then
      run mkdir -p "${config.xdg.configHome}/opencode"
      run rm -f "$opencode_config"
      run ln -s "profiles/${opencodeDefaultProfile}.json" "$opencode_config"
    fi
  '';
}
