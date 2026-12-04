{ self, ... }:
{
  # PRIME offload for a laptop with an AMD iGPU and an NVIDIA GPU: the iGPU runs the desktop, and the
  # GeForce stays powered off until an app is started with `nvidia-offload`. The bus IDs (from lspci)
  # are the machine's, so they go in its host (see omen.nix).
  flake.modules.nixos.amd2nvidia-gpu-offload = {
    imports = with self.modules.nixos; [ radeon-vega-cezanne geforce-gtx-1650-mobile ];
    hardware.nvidia.prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
    };
    hardware.nvidia.powerManagement.finegrained = true;
  };
}
