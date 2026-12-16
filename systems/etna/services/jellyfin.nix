{ lib, pkgs, ... }:
{
  environment.systemPackages = [ pkgs.beets ];

  services.jellyfin = {
    enable = true;
    dataDir = "/var/lib/jellyfin";
  };

  hj.".config/beets/config.yaml" = {
    generator = lib.generators.toYAML { };
    value = {
      directory = "/data/music";
      library = "/data/music/.beets/beets.db";

      import = {
        move = true;
        write = true;
      };

      plugins = [
        "fish" # completions [beet fish]
        "musicbrainz" # get metadata from mb
        "badfiles" # check for corrupted files [beet bad]
        "web" # webui for browsing [beet web]
        "edit" # edit data of files and albums [beet edit]
      ];

      paths = {
        comp = "$albumartist/$album%aunique{}/$track $title";
        default = "$albumartist/$album%aunique{}/$track $title";
        singleton = "$artist/$title%sunique{}/$title";
      };

      # plugin configs
      badfiles.check_on_import = true;
    };
  };
}
