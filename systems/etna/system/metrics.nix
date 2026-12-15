{
  config,
  mystia,
  _utils,
  ...
}:
let
  vmcfg = config.services.victoriametrics;
  vlcfg = config.services.victorialogs;

  vmauthEnv = _utils.setupSingleSecret config "vmauthEnv" { };
  grafanaKey = _utils.setupSingleSecret config "grafanaKey" {
    owner = "grafana";
    group = "grafana";
  };
in
{
  imports = [
    mystia.nixosModules.vmauth
    vmauthEnv.generate
    grafanaKey.generate
  ];

  services = {
    grafana = {
      enable = true;
      settings = {
        server = {
          http_addr = "0.0.0.0";
          http_port = 2432;
          root_url = "https://grafana.uku3lig.net";
        };
        security.secret_key = "$__file{${grafanaKey.path}}";
      };
    };

    victoriametrics = {
      enable = true;
      listenAddress = "127.0.0.1:9090";
      retentionPeriod = "5y";
    };

    victorialogs = {
      enable = true;
      listenAddress = ":9428";
      extraOptions = [ "-retentionPeriod=90d" ];
    };

    vmagent = {
      enable = true;
      prometheusConfig = {
        global.scrape_interval = "15s";

        # node scraping is sent to vm directly via vmauth
        scrape_configs = [
          {
            job_name = "victoriametrics";
            static_configs = [ { targets = [ "${toString vmcfg.listenAddress}" ]; } ];
            relabel_configs = [
              {
                target_label = "instance";
                replacement = "etna";
              }
            ];
          }
        ];
      };
    };

    vmauth = {
      enable = true;
      listenAddress = "0.0.0.0:9089";
      environmentFile = vmauthEnv.path;
      authConfig.users = [
        {
          bearer_token = "%{VM_AUTH_TOKEN}";
          url_prefix = "http://${vmcfg.listenAddress}";
        }
        {
          bearer_token = "%{VL_AUTH_TOKEN}";
          url_prefix = "http://localhost${vlcfg.listenAddress}";
        }
      ];
    };
  };
}
