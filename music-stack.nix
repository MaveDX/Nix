{ config, pkgs, lib, ... }:

let
  user = "ozgur";
  group = "users";
  musicDir = "/mnt/NVME/Music";
in
{
  # ---------------------------------------------------------------------------
  # 1. Storage & State Directory Permissions (Declarative)
  # ---------------------------------------------------------------------------
  systemd.tmpfiles.rules = [
    "d ${musicDir} 0775 ${user} ${group} -"
    "d ${musicDir}/.incomplete 0775 ${user} ${group} -"
    "Z ${musicDir} 0775 ${user} ${group} -"
    # Capital 'Z' recursively transfers ownership of navidrome.db and cache to ozgur:
    "d /var/lib/slskd 0775 ${user} ${group} -"
    "Z /var/lib/slskd 0775 ${user} ${group} -"
    "d /var/lib/navidrome 0775 ${user} ${group} -"
    "Z /var/lib/navidrome 0775 ${user} ${group} -"
  ];

  # ---------------------------------------------------------------------------
  # 2. Streaming Server: Navidrome (Runs as your user)
  # ---------------------------------------------------------------------------
  services.navidrome = {
    enable = true;

    openFirewall = false;
    settings = {
      Address = "0.0.0.0"; # Binds safely without boot-time Tailscale race conditions
      Port = 4533;
      MusicFolder = musicDir;
      DataFolder = "/var/lib/navidrome";
      ScanInterval = "1m"; # Fixed: 'ScanSchedule' is deprecated/ignored in Navidrome
      SessionTimeout = "24h";
      CoverArtPriority = "embedded, cover.*, folder.*, front.*, external";
      LyricsPriority = ".ttml,.yaml,.yml,.elrc,.lrc,.srt,embedded,nd-lyrics";
    };
  };

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 4533 ];

  # Force Navidrome systemd service to run as your user
  systemd.services.navidrome = {
    serviceConfig = {
      User = lib.mkForce user;
      Group = lib.mkForce group;
      Restart = "always";
      RestartSec = "5";
    };
  };


  # ---------------------------------------------------------------------------
  # 3. Handy Desktop & CLI Utilities
  # ---------------------------------------------------------------------------
  environment.systemPackages = [
    pkgs.ffmpeg
    pkgs.spotdl        # CLI Spotify ripper
    pkgs.picard
  ];

}
