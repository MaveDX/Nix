{ config, ... }:
let
  dotfiles = "${config.xdg.configHome}/nixos/Dotfiles";
  dirs = [
    "fish"
    "noctalia"
    "sonora"
    "sunshine"
    "systemd"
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
