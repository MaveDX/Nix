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

    home-manager = {
       url = "github:nix-community/home-manager";
       inputs.nixpkgs.follows = "nixpkgs";
     };

    nix-index-database = {
       url = "github:nix-community/nix-index-database";
       inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord.url = "github:4evy/nixcord";

    wayland-scrollbar.url = "github:MaveDX/Wayland-Scrollbar";

    sonora.url = "github:sonorahq/sonora";

    cressida = {
      url = "github:Ly-sec/Cressida";
    };

    termlrc.url = "github:MaveDX/TermLRC";

  };

  outputs = { self, nixpkgs, nix-index-database, umbriel, luciole, ... }@inputs: {
    # use "nixos", or your hostname as the name of the configuration
    # it's a better practice than "default" shown in the video
    nixosConfigurations.Everdawn = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = {inherit inputs;};
      modules = [
          {
          nixpkgs.overlays = [

          ];
        }

        ./configuration.nix
        inputs.home-manager.nixosModules.default
        nix-index-database.nixosModules.default
        luciole.nixosModules.default


      ];
    };
  };
}
