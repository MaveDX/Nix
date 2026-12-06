{ config, pkgs, inputs, ... }:

{

environment.systemPackages = with pkgs; [
    fastfetch
    python314Packages.pip
    neovim
    protonplus
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
    git
    btop-rocm
    yt-dlp
    wl-clipboard
    faugus-launcher
    jellyfin
    jellyfin-web
    jellyfin-ffmpeg
    mpv
    playerctl
    cava
    python314
    mangohud
    qbittorrent
    wget
    unzip
    p7zip
    cargo
    qt6Packages.qt6ct
    xdg-desktop-portal-gtk
    libreoffice-stable
    zed-editor
    clinfo
    ocl-icd
    ffmpegthumbnailer
    unrar
    qimgv
    krita
    bibata-cursors
    heroic
    mangojuice
    nix-init
    vivaldi
    distrobox
    rnnoise-plugin
    prismlauncher
    podman-compose
    whatsie
    zip
    socat
    github-cli
    nix-ld
    pcsx2
    jq
    wlr-randr
    inputs.sonora.packages.${system}.default
    inputs.cressida.packages.${system}.default
    inputs.termlrc.packages.${system}.default
    rsgain
    ddcutil
    google-antigravity-ide
    google-antigravity
    gcc
    mold
    bitwarden-desktop
    epic-games-launcher
    inputs.peepers.packages.${pkgs.stdenv.hostPlatform.system}.default

    #Secure Boot
    sbctl

    #Folder Colours
    papirus-folders
    gtk3

  ];

}
