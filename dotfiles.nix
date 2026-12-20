{ config, ... }:
let
  dotfiles = "${config.xdg.configHome}/nixos/Dotfiles";
  dirs = [
    "noctalia"
    "sonora"
    "sunshine"
    "umbriel"
    "xdg-desktop-portal"
    "zed"
  ];
in
{
  xdg.configFile = builtins.listToAttrs (map (name: {
    inherit name;
    value.source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${name}";
  }) dirs);
}
