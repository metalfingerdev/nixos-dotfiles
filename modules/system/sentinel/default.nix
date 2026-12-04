{ inputs, ... }:
{
  flake.modules.nixos.sentinel = {
    # Sentinel (github:AIZEN-Hado/Sentinel), my security monitor. `sentinel watch` starts at boot as root and
    # only reads and alerts (journalctl -u sentinel): it never changes the firewall or stops a process.
    # Root and unsandboxed on purpose: it needs every process in /proc, eBPF, perf counters and netlink.
    # flake.lock pins the commit, so read the new ones before `nix flake update sentinel`.
    imports = [ inputs.sentinel.nixosModules.default ];
    services.sentinel.enable = true;
  };
}
