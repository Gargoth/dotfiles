{ config, pkgs, lib, opencodeDefaultProfile, ... }:
let
  dotfiles = "${config.home.homeDirectory}/repos/dotfiles";
  link = name: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${name}";
  configDirs = [ "fish" "nvim" "tuicr" ];
  opencodeEntries = [
    "opencode.jsonc"
    "cli.json"
    "plugins"
    "agents"
    "commands"
    "herdr-tui-session.js"
    "herdr-opencode"
    "profiles"
  ];
  antigravityConfigEntries = [
    "rules/antigravity-adapter.md"
    "skills.json"
    "agents/clanker.md"
    "agents/escalate.md"
    "agents/reviewer.md"
    "hooks.json"
    "hooks/herdr-agent-state.sh"
  ];
  opencodeProfileFile = "opencode/profiles/${opencodeDefaultProfile}.json";
  profileConfig = builtins.fromJSON (builtins.readFile (./. + "/${opencodeProfileFile}"));
  rawMcpServers = profileConfig.mcp.servers or { };
  enabledMcpServers = lib.filterAttrs (name: s:
    let
      enabled = s.enabled or true;
    in
    if builtins.isBool enabled then
      enabled
    else
      throw "MCP server '${name}' in ${opencodeProfileFile} has non-boolean 'enabled'"
  ) rawMcpServers;
  antigravityMcpServers = lib.mapAttrs (name: s:
    if (s.type or "") == "remote" && builtins.isString (s.url or null) && s.url != "" then
      { url = s.url; } // lib.optionalAttrs (s ? headers) { inherit (s) headers; }
    else if (s.type or "") == "local" && builtins.isList (s.command or null) && (s.command != [ ]) then
      {
        command = builtins.head s.command;
      }
      // lib.optionalAttrs (builtins.length s.command > 1) { args = builtins.tail s.command; }
      // lib.optionalAttrs (s ? environment) { env = s.environment; }
    else
      throw "Unsupported or invalid MCP server '${name}' in ${opencodeProfileFile}"
  ) enabledMcpServers;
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
    "ghostty/config".source = link "ghostty/config";
    "ghostty/themes/dankcolors".source = link "ghostty/themes/dankcolors";
    "herdr/config.toml".source = link "herdr/config.toml";
    "herdr/scripts".source = link "herdr/scripts";
    "opencode/AGENTS.md".source = link "ai/AGENTS.md";
    "opencode/skills".source = link "ai/skills";
    "tmux/tmux.conf".source = link "tmux/tmux.conf";
    "tmux/plugins.conf".text =
      ''set-option -g default-shell "${pkgs.fish}/bin/fish"'' + "\n"
      + lib.concatMapStrings
        (plugin: ''run-shell "${plugin.rtp}"'' + "\n")
        (with pkgs.tmuxPlugins; [ sensible pain-control yank ]);
  } // lib.listToAttrs (map (name: {
    name = "opencode/${name}";
    value.source = link "opencode/${name}";
  }) opencodeEntries);

  home.file = {
    ".gemini/config/AGENTS.md".source = link "ai/AGENTS.md";
    ".gemini/antigravity-cli/themes/catppuccin-mocha.json".source =
      link "antigravity/themes/catppuccin-mocha.json";
  } // lib.listToAttrs (map (name: {
    name = ".gemini/config/${name}";
    value.source = link "antigravity/${name}";
  }) antigravityConfigEntries)
  // lib.optionalAttrs (antigravityMcpServers != { }) {
    ".gemini/config/plugins/opencode-mcp/plugin.json".text =
      builtins.toJSON { name = "opencode-mcp"; } + "\n";
    ".gemini/config/plugins/opencode-mcp/mcp_config.json".text =
      builtins.toJSON { mcpServers = antigravityMcpServers; } + "\n";
  };

  home.activation.opencodeProfile = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    opencode_config="${config.xdg.configHome}/opencode/opencode.json"
    if [ ! -e "$opencode_config" ]; then
      run mkdir -p "${config.xdg.configHome}/opencode"
      run rm -f "$opencode_config"
      run ln -s "profiles/${opencodeDefaultProfile}.json" "$opencode_config"
    fi
  '';
}
