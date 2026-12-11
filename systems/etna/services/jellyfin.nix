{ lib, pkgs, ... }:
let
  beets-filetote = pkgs.python3Packages.beets-filetote.overrideAttrs (p: {
    version = "1.4.0";

    src = p.src.overrideAttrs {
      hash = "sha256-QUihIkVqDfNI8CSF+/+/mqEHCg9hbiVZhOodA/5WrWg=";
    };

    meta.broken = false;
  });

  beets = pkgs.python3.pkgs.beets.override {
    pluginOverrides = {
      filetote = {
        enable = true;
        propagatedBuildInputs = [ beets-filetote ];
      };
    };
  };
in
{
  environment.systemPackages = [ beets ];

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
        "filetote" # import extra files
      ];

      paths = {
        comp = "$albumartist/$album%aunique{}/$track $title";
        default = "$albumartist/$album%aunique{}/$track $title";
        singleton = "$artist/$title%sunique{}/$title";
      };

      # plugin configs
      badfiles.check_on_import = true;
      filetote.extensions = ".*";
    };
  };
}
