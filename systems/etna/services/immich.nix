{ config, ... }:
{
  services.immich = {
    enable = true;
    host = "0.0.0.0";

    mediaLocation = "/data/immich";
    accelerationDevices = [ "/dev/dri/renderD129" ];

    environment = {
      TZ = "Europe/Paris";
    };
  };

  services.borgbackup.jobs.immich = config.passthru.makeBorg "immich" "/data/immich" // {
    exclude = [
      "*/thumbs/"
      "*/encoded-video/"
    ];
  };
}
