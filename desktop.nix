{ config, ... }:
let
  dotfiles = "${config.home.homeDirectory}/repos/dotfiles";
in
{
  xdg.configFile."regolith3/sway/config.d/60-outputs".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/regolith3/sway/config.d/60-outputs";
  xdg.configFile."niri/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/niri/config.kdl";
}
