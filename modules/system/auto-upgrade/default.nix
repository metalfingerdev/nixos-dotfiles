{ ... }:
{
  # In no host's list. Every night, build the latest push on GitHub and make it the default for the next
  # boot ("boot": the previous version stays in the boot menu); nixos-rebuild picks the host by hostname.
  # A host that lists this sets `system.autoUpgrade.flake` to its own repo. It is a GitHub ref because a
  # service can't see $NIXOS_FLAKE, which is a Home Manager value, and a checkout isn't pushed anyway.
  flake.modules.nixos.auto-upgrade = {
    system.autoUpgrade = {
      enable = true;
      dates = "04:00";
      operation = "boot";
    };
  };
}
