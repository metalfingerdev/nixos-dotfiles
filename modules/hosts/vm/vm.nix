{ ... }:
{
  flake.modules.nixos.vm = {
    imports = [ ./_hardware.nix ];
    nixpkgs.hostPlatform = "x86_64-linux";
    networking.hostName = "vm";
    # The NixOS release you first install with; never change it afterwards.
    system.stateVersion = "26.05";
    time.timeZone = "Asia/Kolkata";

    # The host joins two modules: the greeter's Quickshell needs software GL where vmware's GPU can't
    # hand it DMA-BUFs. Its screen rule is config/hypr/hosts/vm/monitors.lua.
    greeter.softwareGL = true;

    # A small /boot: keep few generations.
    boot.loader.systemd-boot.configurationLimit = 3;
  };
}
