{
  pkgs,
  config,
  _utils,
  ...
}:
let
  secrets = _utils.setupSharedSecrets config {
    secrets = [
      "vlAuthToken"
      "vmAuthToken"
    ];
  };
in
{
  imports = [
    ./common.nix

    ../modules/nginx.nix

    secrets.generate
  ];

  boot.kernelPackages = pkgs.linuxPackages_6_18;

  environment = {
    variables.EDITOR = "nvim";
    systemPackages = with pkgs; [
      ghostty.terminfo
      neovim
    ];
  };

  networking = {
    # managed by networkd
    useDHCP = false;
    networkmanager.enable = false;
  };

  systemd.network.enable = true;

  services = {
    tailscale.extraUpFlags = [ "--advertise-exit-node" ];
    redis.package = pkgs.valkey;
    # not all servers have postgres, but we sync the version just in case
    postgresql.package = pkgs.postgresql_18;

    openssh = {
      enable = true;

      hostKeys = [
        {
          type = "mldsa44-ed25519";
          path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
        }
      ];

      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        X11Forwarding = false;
        UseDns = false;

        # Use key exchange algorithms recommended by `nixpkgs#ssh-audit`
        KexAlgorithms = [
          "mlkem768nistp256-sha256"
          "mlkem768x25519-sha256"
          "sntrup761x25519-sha512"
        ];
      };
    };

    prometheus.exporters.node = {
      enable = true;
      port = 9091;
      enabledCollectors = [ "systemd" ];
    };

    vmagent = {
      enable = true;
      remoteWrite.url = "https://metrics.uku3lig.net/api/v1/write";
      extraArgs = [ "-remoteWrite.bearerTokenFile=\${CREDENTIALS_DIRECTORY}/vm_auth_token" ];
      prometheusConfig = {
        global.scrape_interval = "15s";

        scrape_configs = [
          {
            job_name = "node";
            static_configs = [
              { targets = [ "localhost:${toString config.services.prometheus.exporters.node.port}" ]; }
            ];
            relabel_configs = [
              {
                target_label = "instance";
                replacement = config.networking.hostName;
              }
            ];
          }
        ];
      };
    };

    vlagent = {
      enable = true;
      remoteWrite.url = "https://metrics.uku3lig.net/insert/native";
      extraArgs = [
        "-httpListenAddr=127.0.0.1:9429"
        # vlagent module escapes the args, so we can't subsititute CREDENTIALS_DIRECTORY
        "-remoteWrite.bearerTokenFile=/run/credentials/vlagent.service/vl_auth_token"
      ];
    };

    journald.upload = {
      enable = true;
      settings.Upload.URL = "http://localhost:9429/insert/journald";
    };
  };

  systemd = {
    services = {
      vlagent.serviceConfig.LoadCredential = [ "vl_auth_token:${secrets.get "vlAuthToken"}" ];
      vmagent.serviceConfig.LoadCredential = [ "vm_auth_token:${secrets.get "vmAuthToken"}" ];
      tailscaled.restartIfChanged = false;
    };

    # For more detail, see:
    #   https://0pointer.de/blog/projects/watchdog.html
    settings.Manager = {
      # systemd will send a signal to the hardware watchdog at half the interval defined here, so every 10s.
      # If the hardware watchdog does not get a signal for 20s, it will forcefully reboot the system.
      RuntimeWatchdogSec = "20s";
      # Forcefully reboot if the final stage of the reboot hangs without progress for more than 30s.
      # For more info, see:
      #   https://utcc.utoronto.ca/~cks/space/blog/linux/SystemdShutdownWatchdog
      RebootWatchdogSec = "30s";
    };

    sleep.settings.Sleep = {
      AllowSuspend = "no";
      AllowHibernation = "no";
    };
  };
}
