{
  description = "Leinad's NixOS + Hyprland workstation configuration";

  inputs = {
    # Stable base. You can change this to nixos-26.05 when you decide to move
    # to that release and update home-manager to release-26.05 as well.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";

    # Unstable channel, used selectively via the `pkgs.unstable.*` overlay
    # for packages that move too fast for the stable release (e.g. claude-code).
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-25.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, ... }@inputs:
    let
      system = "x86_64-linux";
      username = "leinad";
      hostname = "coder";

      overlay-unstable = final: prev: {
        unstable = import nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
        };
      };

      specialArgs = {
        inherit inputs;
        inherit username hostname;
      };

      # The whole system, shared by the real host and the screenshot test VM.
      systemModules = [
        ({ ... }: { nixpkgs.overlays = [ overlay-unstable ]; })
        ./configuration.nix
        home-manager.nixosModules.home-manager

        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "backup";

          home-manager.users.${username} = import ./home.nix;
        }
      ];

      pkgs = nixpkgs.legacyPackages.${system};

      # Boots the desktop in a VM and screenshots it (tests/desktop-visual.nix).
      # record = false compares against tests/baselines; true only captures.
      desktopVisual = record: import ./tests/desktop-visual.nix {
        inherit pkgs systemModules specialArgs username record;
      };

      # Boots to the Quickshell login screen and screenshots it.
      greeterVisual = record: import ./tests/greeter-visual.nix {
        inherit pkgs systemModules specialArgs record;
      };

      # Renders the Tsukimi wallpaper at four times of day (no VM).
      tsukimi = record: import ./tests/tsukimi.nix { inherit pkgs record; };
    in
    {
      nixosConfigurations.${hostname} = nixpkgs.lib.nixosSystem {
        inherit system specialArgs;
        modules = systemModules;
      };

      checks.${system} = {
        desktop-visual = desktopVisual false;
        greeter-visual = greeterVisual false;
        tsukimi = tsukimi false;
      };

      # New baselines: tests/update-baselines.sh builds these and copies the shots.
      packages.${system} = {
        desktop-visual-screenshots = desktopVisual true;
        greeter-visual-screenshots = greeterVisual true;
        tsukimi-renders = tsukimi true;
      };
    };
}
