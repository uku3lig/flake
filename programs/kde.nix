{ pkgs, ... }:
{
  imports = [ ./plm.nix ];

  services.desktopManager.plasma6.enable = true;

  programs = {
    ssh.startAgent = false;
    kdeconnect.enable = true;
  };

  environment = {
    systemPackages = with pkgs; [
      gnome-calculator
    ];

    plasma6.excludePackages = with pkgs.kdePackages; [
      plasma-browser-integration
      elisa
      okular
      kate
      khelpcenter
    ];
  };
}
