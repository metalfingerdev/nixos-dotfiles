let
  # qBittorrent picks a random port on first run: set this one in its settings (Connection) to match.
  port = 51413;
in
{
  # Without inbound peer connections, torrents with few seeders stall and seeding barely works.
  flake.modules.nixos.bittorrent = { pkgs, lib, ... }: {
    environment.systemPackages = [ pkgs.qbittorrent ];
    xdg.mime.defaultApplications = lib.genAttrs [ "application/x-bittorrent" "x-scheme-handler/magnet" ]
      (_: "org.qbittorrent.qBittorrent.desktop");
    networking.firewall.allowedTCPPorts = [ port ];
    networking.firewall.allowedUDPPorts = [ port ];
  };
}
