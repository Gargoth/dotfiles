{ config, ... }:
let
  dotfiles = "${config.home.homeDirectory}/repos/dotfiles";
in
{
  xdg.configFile."umbriel/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/umbriel/config.toml";
}
