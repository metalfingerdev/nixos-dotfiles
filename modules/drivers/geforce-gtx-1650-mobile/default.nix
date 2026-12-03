{ ... }:
{
  # omen's GeForce GTX 1650 Mobile (Turing): NVIDIA's own driver in place of nouveau. A laptop with a second GPU also needs PRIME, whose bus
  # IDs belong in that host's module (see omen.nix).
  flake.modules.nixos.geforce-gtx-1650-mobile = { lib, ... }: {
    hardware.graphics.enable = true;
    # How NixOS picks the driver, with or without an X server.
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      # The open kernel module, which NVIDIA recommends from Turing (GTX 16xx, RTX 20xx) on. Older
      # cards need false in their host.
      open = lib.mkDefault true;
      # Keeps video memory across suspend, so apps on the GPU survive it.
      powerManagement.enable = true;
    };
    # btop reads NVIDIA cards through the driver's libnvidia-ml, and nixpkgs only puts the driver's
    # library path in btop with cudaSupport. With PRIME offload, an open btop keeps the card awake.
    nixpkgs.overlays = [ (final: prev: { btop = prev.btop.override { cudaSupport = true; }; }) ];
  };
}
