{ self, ... }:
{
  # Streaming and downloads. qBittorrent opens a port in the firewall, so a host picks this bundle only
  # if it wants that.
  flake.modules.nixos.media.imports = with self.modules.nixos; [
    stremio
    bittorrent
  ];
}
