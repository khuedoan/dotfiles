{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    darwin = {
      url = "github:lnl7/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager-unstable = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    jovian = {
      url = "github:Jovian-Experiments/Jovian-NixOS";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    nixie.url = "github:khuedoan/nixie";
  };

  nixConfig = {
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
  };

  outputs =
    inputs@{
      nixpkgs,
      nixpkgs-unstable,
      darwin,
      disko,
      nixos-hardware,
      home-manager,
      home-manager-unstable,
      nixie,
      ...
    }:
    let
      packageOverlay =
        final: prev:
        let
          system = final.stdenv.hostPlatform.system;
        in
        {
          unstable = import nixpkgs-unstable {
            inherit system;
            config = prev.config;
          };

          unofficial = inputs.llm-agents.packages.${system} // import ./pkgs { pkgs = final; };
        };

      baseModules = [
        ./base
        {
          nixpkgs.overlays = [ packageOverlay ];
        }
      ];

      mkHost =
        {
          host,
          system,
          nixpkgsSource ? nixpkgs,
          homeManagerSource ? home-manager,
          extraModules ? [ ],
        }:
        let
          platform = nixpkgsSource.lib.systems.elaborate system;
          builder = if platform.isDarwin then darwin.lib.darwinSystem else nixpkgsSource.lib.nixosSystem;
          systemModules =
            if platform.isDarwin then
              [
                homeManagerSource.darwinModules.home-manager
              ]
            else
              [
                disko.nixosModules.disko
                homeManagerSource.nixosModules.home-manager
              ];
        in
        builder {
          inherit system;
          specialArgs = {
            inherit inputs platform;
          };
          modules =
            baseModules
            ++ systemModules
            ++ extraModules
            ++ [
              {
                networking.hostName = host;
              }
              ./hosts/${host}.nix
            ];
        };

      # Standalone home-manager on a machine without NixOS or nix-darwin
      # (e.g. the Grok Bot box, or Fedora): hosts/<host>.nix is a home-manager
      # module, built as homeConfigurations."<user>@<host>".
      mkHome =
        {
          host,
          user,
          system,
          nixpkgsSource ? nixpkgs,
          homeManagerSource ? home-manager,
        }:
        homeManagerSource.lib.homeManagerConfiguration {
          pkgs = import nixpkgsSource {
            inherit system;
            overlays = [ packageOverlay ];
          };
          extraSpecialArgs = { inherit inputs; };
          modules = [
            {
              home.username = user;
              home.homeDirectory = nixpkgs.lib.mkDefault (
                if nixpkgs.lib.hasSuffix "darwin" system then "/Users/${user}" else "/home/${user}"
              );
            }
            ./hosts/${host}.nix
          ];
        };

      # host -> mkHome arguments. Add a machine here to get its
      # homeConfigurations entry, CI build and flake check.
      homeHosts = {
        botvm = {
          user = "box";
          system = "x86_64-linux";
        };
      };

      homeConfigurations = nixpkgs.lib.mapAttrs' (
        host: args: nixpkgs.lib.nameValuePair "${args.user}@${host}" (mkHome ({ inherit host; } // args))
      ) homeHosts;
    in
    {
      nixosConfigurations = {
        installer = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            nixie.nixosModules.nixie-agent
            ./hosts/installer.nix
          ];
        };
        ryzentower = mkHost {
          host = "ryzentower";
          system = "x86_64-linux";
          nixpkgsSource = nixpkgs-unstable;
          homeManagerSource = home-manager-unstable;
        };
        thinkpadz13 = mkHost {
          host = "thinkpadz13";
          system = "x86_64-linux";
          extraModules = [
            nixos-hardware.nixosModules.lenovo-thinkpad-z13-gen1
          ];
        };
        codeserver = mkHost {
          host = "codeserver";
          system = "x86_64-linux";
        };
        codeserver2 = mkHost {
          host = "codeserver2";
          system = "aarch64-linux";
        };
      };

      darwinConfigurations = {
        "MacBookPro" = mkHost {
          host = "MacBookPro";
          system = "aarch64-darwin";
        };
        "AS-GXL19NXYYQ" = mkHost {
          host = "AS-GXL19NXYYQ";
          system = "aarch64-darwin";
        };
        macos-test = mkHost {
          host = "macos-test";
          system = "aarch64-darwin";
        };
      };

      inherit homeConfigurations;

      # checks.<system>."home-<user>@<host>": every home configuration builds
      checks = nixpkgs.lib.foldlAttrs (
        acc: name: home:
        nixpkgs.lib.recursiveUpdate acc {
          ${home.pkgs.stdenv.hostPlatform.system}."home-${name}" = home.activationPackage;
        }
      ) { } homeConfigurations;

      devShells = nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = [ pkgs.just pkgs.nh ] ++ nixpkgs.lib.optionals (system == "x86_64-linux") [
              nixie.packages.${system}.default
              pkgs.nixos-anywhere
            ];
          };
        }
      );
    };
}
