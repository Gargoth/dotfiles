{ config, ... }:
let
  dotfiles = "${config.home.homeDirectory}/repos/dotfiles";
in
{
  xdg.configFile."niri/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/niri/config.kdl";
}
