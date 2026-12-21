{
  lib,
  pkgs,
  config,
  _utils,
  ...
}:
let
  frpToken = _utils.setupSharedSecrets config { secrets = [ "frpToken" ]; };
  secrets = _utils.setupSecrets config {
    secrets = [
      "borgSshKey"
      "borgPassphrase"
    ];
  };
in
{
  assertions = [
    {
      assertion = lib.versionAtLeast config.boot.kernelPackages.kernel.version "6.6.31";
      message = "Linux kernel is too old! Please upgrade to ~6.6.31 or 6.9+";
    }
    {
      assertion = lib.versions.majorMinor pkgs.borgbackup.version == "1.4";
      message = "Borg is not version 1.4! Got: ${pkgs.borgbackup.version}";
    }
  ];

  passthru = {
    makeBorg = name: paths: {
      inherit paths;
      repo = "ssh://u488412@u488412.your-storagebox.de:23/./${name}";
      encryption = {
        mode = "repokey";
        passCommand = "cat ${secrets.get "borgPassphrase"}";
      };
      compression = "zstd,7";
      extraArgs = [ "--remote-path=borg-1.4" ];
      extraCreateArgs = [ "--stats" ];
      extraPruneArgs = [ "--stats" ];
      extraCompactArgs = [ "--verbose" ];
      startAt = "daily";
      prune.keep = {
        daily = 7;
        weekly = 4;
        monthly = 2;
      };
      environment = {
        BORG_RSH = "ssh -i ${secrets.get "borgSshKey"}";
      };
    };
  };

  imports = [
    frpToken.generate
    secrets.generate

    ./games
    ./matrix
    ./services
    ./system
  ];

  boot = {
    loader.systemd-boot.enable = true;
    kernelParams = [ "memmap=128K$0x48c0b0000" ];
  };

  hardware.graphics.enable = true;

  systemd.network.networks."30-eno1" = {
    matchConfig.Name = "eno1";
    networkConfig.DHCP = "yes";
  };

  services = {
    jmusicbot = {
      enable = true;
      stateDir = "/var/lib/jmusicbot";
    };

    openssh.openFirewall = true;
    nginx.enable = true;

    frp.instances.default = {
      enable = true;
      role = "client";
      environmentFiles = [ (frpToken.get "frpToken") ];
      settings = {
        serverAddr = "49.13.148.129";
        serverPort = 7000;
        auth = {
          method = "token";
          token = "{{ .Envs.FRP_TOKEN }}";
        };
      };
    };
  };

  virtualisation = {
    docker.enable = true;
    oci-containers.backend = "docker";
  };

  system.replaceDependencies.replacements = [
    {
      oldDependency = pkgs.btop;
      newDependency = pkgs.btop.overrideAttrs (p: {
        patches = [
          (pkgs.fetchpatch2 {
            url = "https://github.com/aristocratos/btop/pull/1978.diff";
            hash = "sha256-lTwUtW1Kd+plZ0pWifSFcoMAR10kLTIqjrqQpW81OFA=";
          })
        ]
        ++ (p.patches or [ ]);
      });
    }
  ];
}
