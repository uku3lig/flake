{
  lib,
  inputs,
  ...
}:
let
  mkUtils = import ../global/utils.nix;

  toSystem =
    name:
    {
      role,
      system,
      username ? "julie",
    }:
    (inputs.nixpkgs-patcher or inputs.nixpkgs).lib.nixosSystem {
      inherit system;

      modules = [
        ./${name}
        ./${name}/hardware-configuration.nix
        ../configs/${role}.nix

        { networking.hostName = name; }
      ];

      specialArgs = inputs // {
        inherit username;

        _utils = mkUtils {
          inherit lib;
          pkgs = inputs.nixpkgs.legacyPackages.${system};
        };

        camascaPkgs = inputs.camasca.packages.${system};
      };
    };
in
{
  flake.nixosConfigurations = lib.mapAttrs toSystem {
    fuji = {
      role = "desktop";
      system = "x86_64-linux";
    };

    fuji-wsl = {
      role = "client";
      system = "x86_64-linux";
    };

    kilimandjaro = {
      role = "laptop";
      system = "x86_64-linux";
    };

    mottarone = {
      role = "laptop";
      system = "x86_64-linux";
      username = "leo";
    };

    etna = {
      role = "server";
      system = "x86_64-linux";
    };

    vesuvio = {
      role = "server";
      system = "aarch64-linux";
    };
  };
}
