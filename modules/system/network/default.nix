{ ... }:
{
  # NetworkManager (the island's Network view, nmcli) and the firewall: nothing is reachable from outside
  # unless a feature opens a port (bittorrent does). Users get the networkmanager group in their module.
  flake.modules.nixos.network = { ... }: {
    networking.networkmanager.enable = true;
    # Connectivity checking: NetworkManager asks each connection now and then whether it reaches the internet, and a
    # connection that doesn't (a cable to a router with nothing behind it) has its default route put last, so a working
    # one (a phone's hotspot) carries the traffic, and its DNS with it. Without it a dead wired link stays the default
    # route because wired is preferred. GNOME's check page, as GNOME uses it: it learns only that this machine is online.
    # Every 5 minutes (NetworkManager's default), and at once whenever a connection comes up or changes.
    networking.networkmanager.settings.connectivity = {
      enabled = true;
      uri = "http://nmcheck.gnome.org/check_network_status.txt";
      response = "NetworkManager is online";
      interval = 300;
    };
    networking.firewall.enable = true;
  };
}