{
  description = "NixOS from scratch";
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/master";
    # Android Studio and android-tools only, so they can update on their own:
    # `nix flake update nixpkgs-android`
    nixpkgs-android.url = "github:nixos/nixpkgs/master";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Theme Studio, a project of its own (github.com/SetToNiko/theme-studio)
    theme-studio = {
      url = "github:SetToNiko/theme-studio";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-android,
      home-manager,
      theme-studio,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # One NixOS system per machine: shared base + hosts/<host> overrides.
      # `host` is passed to every module so shared config can refer to it.
      mkHost =
        host:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit host; };
          modules = [
            ./modules/base.nix
            ./hosts/${host}
            home-manager.nixosModules.home-manager
            {
              nixpkgs.overlays = [
                (
                  final: prev:
                  let
                    android = import nixpkgs-android {
                      system = prev.stdenv.hostPlatform.system;
                      config = prev.config; # keeps allowUnfree and the Android license
                    };
                  in
                  {
                    inherit (android) android-studio android-tools;
                  }
                )
              ];
            }
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                extraSpecialArgs = { inherit host; };
                users.niko.imports = [
                  ./home/base.nix
                  theme-studio.homeManagerModules.default
                  ./hosts/${host}/home.nix
                ];
                backupFileExtension = "backup";
              };
            }
          ];
        };
    in
    {
      nixosConfigurations = {
        laptop = mkHost "laptop";
        desktop = mkHost "desktop";
      };

      # Theme Studio (the theme-studio input), e.g.
      # `nix run ~/dotfiles-nixos#theme-studio`.
      packages.${system}.theme-studio = theme-studio.packages.${system}.default;

      # One dev shell per file in devshells/: devshells/<name>.nix becomes
      # devShells.<name>, used from a project with `use flake ~/dotfiles-nixos#<name>`.
      # The shell's name is set to <name> so the prompt (starship nix_shell) shows it.
      devShells.${system} = nixpkgs.lib.mapAttrs' (
        file: _:
        let
          name = nixpkgs.lib.removeSuffix ".nix" file;
        in
        nixpkgs.lib.nameValuePair name (
          (import ./devshells/${file} { inherit pkgs; }).overrideAttrs { inherit name; }
        )
      ) (builtins.readDir ./devshells);
    };
}
