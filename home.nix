{ inputs, config, pkgs, ... }:

{
  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = "ozgur";
  home.homeDirectory = "/home/ozgur";

  imports = [
    inputs.nixcord.homeModules.nixcord
    inputs.wayland-scrollbar.homeManagerModules.default
    ./dotfiles.nix
    ./hue-noctalia.nix
    ./browser-startpage.nix
  ];

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "25.11"; # Please read the comment before changing.

  programs.ghostty = {
    enable = true;

    enableBashIntegration = true;
    enableFishIntegration = true;

    settings = {
      background-opacity = 0.9;
      background-blur = true;
      font-family = "Maple Mono NF";
      font-size = 12;
      window-width = 500;
      window-height = 700;
      scrollback-limit = 15000;
      mouse-scroll-multiplier = 3;
      window-padding-x = 10;
      window-padding-y = 10;
      macos-titlebar-style = "hidden";
      cursor-style = "bar";
      confirm-close-surface = false;
      quit-after-last-window-closed = false;
      theme = "noctalia";
    };
  };

  services.waylandScrollbar = {
    enable = true;
    position = "top"; # or "top" (default: "top")
    height = 10;         # Thickness in pixels (default: 10)
    speed = 2.5;        # Gesture sensitivity multiplier (default: 12.0)
  };


  home.packages = [
    pkgs.r2modman

  ];

  home.pointerCursor = {
    gtk.enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 24;
  };

  gtk = {
    enable = true;
    colorScheme = "dark";
    cursorTheme = {
      name = "Bibata-Modern-Ice";
      package = pkgs.bibata-cursors;
    };
    iconTheme = {
      name = "Papirus"; # or "Papirus"
      package = pkgs.papirus-icon-theme.override { color = "violet"; };
    };
    gtk4.extraCss = ''
      /*GTK4*/

      @import url("noctalia.css");

      * {
          border-radius: 0;
      }

      window,
      window.background,
      window.csd,
      window.solid-csd,
      window.maximized,
      decoration,
      decoration-overlay,
      button,
      entry,
      popover > contents,
      tooltip,
      .card {
          border-radius: 0;
      }
      windowcontrols,
      windowcontrols button,
      windowcontrols button image {
          min-width: 0;
          min-height: 0;
          margin: 0;
          padding: 0;
          border: none;
          opacity: 0;
          -gtk-icon-size: 0;
      }

    '';

  };


  home.sessionVariables = {
    XCURSOR_THEME = "Bibata-Modern-Ice";
    XCURSOR_SIZE = "24";
  };

# OG Discord
#  programs.nixcord = {
#  enable = true;
#  discord.vencord.enable = true;
#  config = {
#
#    useQuickCss = true;

#    enabledThemes = [
#       #"discord-system24.css"
#      ];

#    themeLinks = [
#      # "https://example.com/theme.css"
#    ];
#    plugins = {
#      silentTyping.enable = true;
#      ClearURLs.enable = true;
#      volumeBooster.enable = true;

#    };
#  };

#};

# Discord Phoenix
programs.nixcord = {
  enable = true;
  discord.phoenix = {
    enable = true;
    clientMod = "sunbird";
  };
  config.plugins.sunbird = {
    call-timer.enable = true;
    silent-typing.enable = true;
    clear-urls.enable = true;
    desktop-themes.enable = true;
    native-titlebar.enable = true;
  };
};


  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;
    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    # org.gradle.console=verbose
    # org.gradle.daemon.idletimeout=3600000
    # '';
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
