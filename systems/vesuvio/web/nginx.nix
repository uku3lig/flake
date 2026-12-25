# vim: foldmethod=marker
{ config, _utils, ... }:
{
  system.julie.nginx.isProxy = true;

  services.nginx = {
    enable = true;
    statusPage = true;

    virtualHosts = {
      "localhost".forceSSL = false;

      # default server
      "vps.uku3lig.net" = {
        default = true;
        addSSL = true;
        forceSSL = false;
        locations."/".return = "404";
      };

      # === everything below this line is for services hosted on etna ===
      # don't forget to add new domains to certificates.nix

      # api {{{
      "api.uku3lig.net" = {
        locations = {
          "/".proxyPass = "http://etna:5000";
          "/tiers".return = "404";
        };
      };
      # }}}

      # cobalt: {{{
      "cobalt.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:9000";
      };
      # }}}

      # forgejo: {{{
      "git.uku3lig.net" = {
        iocaineLocation = "@forgejo";
        locations."@forgejo".proxyPass = "http://etna:3000";

        extraConfig = ''
          client_max_body_size 200M;
        '';
      };
      # }}}

      # immich {{{
      "im.uku.moe" = {
        locations."/" = {
          proxyPass = "http://etna:2283";
          proxyWebsockets = true;
        };

        extraConfig = ''
          client_max_body_size 5000M;
          proxy_read_timeout 600s;
          proxy_send_timeout 600s;
          send_timeout 600s;
        '';
      };
      # }}}

      # jellyfin: {{{
      "jellyfin.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:8096";
      };
      # }}}

      # mediawiki {{{
      "wiki.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:80";
      };
      # }}}

      # memos {{{
      "memos.uku3lig.net" = {
        locations = {
          "/".proxyPass = "http://etna:5230";
          "/api/v1/".proxyPass = "http://etna:5231";
          "/o/r/".proxyPass = "http://etna:5231";
        };
      };
      # }}}

      # metrics {{{
      "grafana.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:2432";
      };

      "metrics.uku3lig.net" = {
        # This is strictly a write-only exposure so anything else can explod.
        locations."/".return = "444";
        locations."/insert/native".proxyPass = "http://etna:9089"; # victorialogs
        locations."~* ^/api/.*/write".proxyPass = "http://etna:9089"; # victoriametrics
      };

      # protected by oauth2proxy
      "vlogs.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:9428";
      };
      # }}}

      # ntfy {{{
      "ntfy.uku3lig.net" = {
        locations."/" = {
          proxyPass = "http://etna:8088";
          proxyWebsockets = true;
        };
      };
      # }}}

      # paperless-ngx {{{
      "paper.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:28981";

        extraConfig = ''
          client_max_body_size 100M;
        '';
      };
      # }}}

      # radicale {{{
      "dav.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:5232";
      };
      # }}}

      # reposilite {{{
      "maven.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:8080";

        extraConfig = ''
          client_max_body_size 500M;
        '';
      };
      # }}}

      # shlink {{{
      "uku.moe" = {
        locations."/".proxyPass = "http://etna:8081";
      };
      # }}}

      # slskd {{{
      "slsk.uku.moe" = {
        locations."/".proxyPass = "http://etna:5030";
      };
      # }}}

      # synapse {{{
      "rei.uku.moe" = {
        locations = {
          "=/.well-known/matrix/server" = _utils.mkNginxJson {
            "m.server" = "rei.uku.moe:443";
          };

          "=/.well-known/matrix/client" = _utils.mkNginxJson {
            "m.homeserver"."base_url" = "https://rei.uku.moe";
            "org.matrix.msc2965.authentication" = {
              "issuer" = "https://auth.rei.uku.moe/";
              "account" = "https://auth.rei.uku.moe/account/";
            };
            "org.matrix.msc4143.rtc_foci" = [
              {
                "type" = "livekit";
                "livekit_service_url" = "https://rei.uku.moe/livekit/jwt";
              }
            ];
          };

          "~ ^/_matrix/client/(.*)/(login|logout|refresh)" = {
            proxyPass = "http://etna:8010"; # mas
            priority = 990;
          };

          "~ ^(/_matrix|/_synapse/client)" = {
            proxyPass = "http://etna:8009";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_read_timeout         600;
              client_max_body_size       1000M;
            '';
          };
        };
      };

      "auth.rei.uku.moe" = {
        locations."/".proxyPass = "http://etna:8010";
      };

      "discord-media.rei.uku.moe" = {
        locations."/".proxyPass = "http://etna:29334";
      };
      # }}}

      # vaultwarden {{{
      "bw.uku3lig.net" = {
        locations."/".proxyPass = "http://etna:8222";
      };
      # }}}

      # zipline {{{
      "zipline.uku3lig.net" = {
        serverAliases = [ "v.uku.moe" ];
        locations."/".proxyPass = "http://etna:3001";

        extraConfig = ''
          client_max_body_size 1000M;
        '';
      };
      # }}}

      # beer!!!!! {{{
      "uku3lig.beer" = {
        locations."/" = {
          root = "/opt";
          tryFiles = "/beer.jpg =404";
        };
      };
      # }}}
    };
  };

  networking.firewall = {
    allowedTCPPorts = [
      80
      443
    ];
    # quic
    allowedUDPPorts = [ 443 ];
  };

  # we depend on etna, which makes nginx fail if it's started before tailscale
  systemd.services.nginx.after = [ "tailscaled.service" ];

  # metrics
  services.prometheus.exporters.nginx = {
    enable = true;
    listenAddress = "127.0.0.1";
  };

  services.vmagent.prometheusConfig.scrape_configs = [
    {
      job_name = "nginx";
      static_configs = [
        { targets = [ "localhost:${toString config.services.prometheus.exporters.nginx.port}" ]; }
      ];
      relabel_configs = [
        {
          target_label = "instance";
          replacement = "vesuvio";
        }
      ];
    }
  ];
}
