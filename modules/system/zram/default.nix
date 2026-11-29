{ ... }:
{
  flake.modules.nixos.zram = {
    # Compressed swap in RAM (zram), up to half the RAM by default. With no swap at all, a big local build
    # (Open WebUI's frontend, since removed, reached ~7 GB) next to the desktop got OOM-killed.
    zramSwap.enable = true;
    # 60 is tuned for swap on disk, where reading a page back is slow. From zram it's a decompression, so
    # the kernel docs suggest above 100 for swap in memory: idle pages go there before the file cache.
    boot.kernel.sysctl."vm.swappiness" = 180;
  };
}
