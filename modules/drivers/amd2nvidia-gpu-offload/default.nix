{ ... }:
{
  # PRIME offload for a laptop with an AMD iGPU and an NVIDIA GPU: the iGPU runs the desktop, and the
  # GeForce stays powered off until an app is started with `nvidia-offload`. The bus IDs (from lspci)
  # are the machine's, so they go in its host (see omen.nix). Needs `geforce-gtx-1650-mobile` and `radeon-vega-cezanne`.
  flake.modules.nixos.amd2nvidia-gpu-offload = {
    hardware.nvidia.prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
    };
    hardware.nvidia.powerManagement.finegrained = true;
  };
}
