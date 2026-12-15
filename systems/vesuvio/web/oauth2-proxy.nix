{ config, _utils, ... }:
let
  secrets = _utils.setupSecrets config {
    secrets = [
      "o2proxyClientSecret"
      "o2proxyCookieSecret"
    ];
  };
in
{
  imports = [ secrets.generate ];

  services = {
    oauth2-proxy = {
      enable = true;

      httpAddress = "0.0.0.0:4180";
      reverseProxy = true;
      trustedProxyIP = [ "127.0.0.1/32" ];

      email.domains = [ "*" ];
      extraConfig.whitelist-domain = [
        "*.uku3lig.net"
        "*.uku.moe"
      ];
      cookie = {
        domain = ".uku3lig.net";
        secure = true;
        name = "__Secure-o2proxy";
        secretFile = secrets.get "o2proxyCookieSecret";
      };

      provider = "oidc";
      clientID = "d5a64397-acea-49f2-815f-87f27b598cf1";
      clientSecretFile = secrets.get "o2proxyClientSecret";
      oidcIssuerUrl = "https://pocket.uku.moe";
      redirectURL = "https://o2proxy.uku3lig.net/oauth2/callback";
      extraConfig = {
        provider-display-name = "Pocket ID";
        # emails are unverified by default in pocket id, but we don't need them to be
        insecure-oidc-allow-unverified-email = true;
        code-challenge-method = "S256";
      };

      nginx = {
        proxy = "http://localhost:4180";
        domain = "o2proxy.uku3lig.net";
        virtualHosts = {
          "vlogs.uku3lig.net" = { };
        };
      };
    };

    nginx.virtualHosts."o2proxy.uku3lig.net".locations."/".proxyPass = "http://localhost:4180";
  };
}
