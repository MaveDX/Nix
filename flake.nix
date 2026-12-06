{
  description = "Nixos config flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    noctalia = {
      url = "github:MaveDX/noctalia/feat/dock-click-action";
      #url = "path:/mnt/NVME/Noctalia";
      #inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    umbriel = {
      url = "github:noctalia-dev/umbriel";
      #inputs.nixpkgs.follows = "nixpkgs";
    };

    luciole = {
      url = "github:noctalia-dev/luciole";
    };

    spicetify-nix.url = "github:Gerg-L/spicetify-nix";

    home-manager = {
       url = "github:nix-community/home-manager";
       inputs.nixpkgs.follows = "nixpkgs";
     };

    nvf.url = "github:notashelf/nvf";

    #  niri-nix = {
    # url = "git+https://codeberg.org/BANanaD3V/niri-nix";
    #};

    millennium = {
      url = "github:SteamClientHomebrew/Millennium/?dir=packages/nix";
      inputs.nixpkgs.follows = "nixpkgs";
      };

    nix-index-database = {
       url = "github:nix-community/nix-index-database";
       inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord.url = "github:4evy/nixcord";

    wayland-scrollbar.url = "github:MaveDX/Wayland-Scrollbar";

    sonora.url = "github:sonorahq/sonora";

    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    cressida = {
      url = "github:Ly-sec/Cressida";
    };

    termlrc.url = "github:MaveDX/TermLRC";

    peepers.url = "github:weegs710/peepers";



  };

  outputs = { self, nixpkgs, nvf, nix-index-database, umbriel, antigravity-nix, luciole, peepers, ... }@inputs: {
    # use "nixos", or your hostname as the name of the configuration
    # it's a better practice than "default" shown in the video
    nixosConfigurations.Everdawn = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = {inherit inputs;};
      modules = [
          {
          nixpkgs.overlays = [
            inputs.millennium.overlays.default
            #inputs.niri-nix.overlays.niri-nix
            inputs.antigravity-nix.overlays.default

          ];
        }

        ./configuration.nix
        inputs.home-manager.nixosModules.default
        nvf.nixosModules.default
        nix-index-database.nixosModules.default
        luciole.nixosModules.default


      ];
    };
  };
}
