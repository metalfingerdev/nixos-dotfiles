{ ... }:
{
  # Template for a new machine (docs/new-machine.md). Only what is true of this machine goes here; the
  # person (account, git identity) is a module of its own in modules/users/, listed in default.nix.
  flake.modules.nixos.example = {
    imports = [ ./_hardware.nix ];
    nixpkgs.hostPlatform = "x86_64-linux";
    networking.hostName = "example"; # CHANGE
    # The NixOS release you first install with; never change it afterwards.
    system.stateVersion = "26.05";

    time.timeZone = "UTC"; # CHANGE: e.g. "Europe/Berlin"
    # Dual-booting Windows: it keeps the hardware clock in local time, so each OS shifts the other's.
    # time.hardwareClockInLocalTime = true;

    # Its screens are the hypr repo's, in hosts/<hostname>.lua. Without that file Hyprland uses each
    # screen's highest refresh rate, so most machines need nothing.

    # Windows' EFI partition is typically 100 MB and each generation takes ~45 MB of kernel and initrd
    # there, so keep few. With a separate /boot (XBOOTLDR, docs/dual-boot.md) raise or remove this, and set
    # boot.loader.efi.efiSysMountPoint = "/efi"; boot.loader.systemd-boot.xbootldrMountPoint = "/boot";
    boot.loader.systemd-boot.configurationLimit = 3;
  };
}
