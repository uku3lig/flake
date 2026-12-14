{ pkgs, config, ... }:
let
  certs = config.security.acme.certs."vps.uku3lig.net".directory;
in
{
  services = {
    kanidm = {
      package = pkgs.kanidm_1_12;

      server = {
        enable = true;
        settings = {
          domain = "kani.uku.moe";
          origin = "https://kani.uku.moe";

          http_client_address_info.x-forward-for = [ "127.0.0.1" ];

          tls_key = "${certs}/key.pem";
          tls_chain = "${certs}/fullchain.pem";
        };
      };
    };

    nginx.virtualHosts."kani.uku.moe".locations."/".proxyPass = "https://localhost:8443";
  };

  users.users.kanidm.extraGroups = [ "acme" ];
}
