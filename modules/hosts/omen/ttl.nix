{ ... }:
{
  # Tethering through the phone drops the TTL by one hop, and the carrier flags traffic that arrives
  # with a lower TTL than the phone itself sends. 65 here means 64 on arrival. The IPv6 hop limit is
  # the same idea; `all` and `default` cover every interface, so no Wi-Fi name is hardcoded.
  # Per-machine (omen is the laptop that tethers), so it lives in the host. Merged into the `omen` module.
  flake.modules.nixos.omen.boot.kernel.sysctl = {
    "net.ipv4.ip_default_ttl" = 65;
    "net.ipv6.conf.all.hop_limit" = 65;
    "net.ipv6.conf.default.hop_limit" = 65;
  };
}
