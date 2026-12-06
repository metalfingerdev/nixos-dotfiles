{ ... }:
{
  flake.modules.nixos.omen = {
    imports = [ ./_hardware.nix ];

    nixpkgs.hostPlatform = "x86_64-linux";
    networking.hostName = "omen";
    time.timeZone = "Asia/Kolkata";
    system.stateVersion = "26.05";

    # The EFI partition is 196 MB, shared with Windows 11's boot manager, and every kernel + initrd
    # takes ~45 MB of it. Lanzaboote writes a new one before deleting old ones, so keep the newest and
    # the running one. The running one counts toward the limit: at 1 it would push out every new build.
    boot.lanzaboote.configurationLimit = 2;

    # the boot splash in the default theme's colours, and a quiet boot (modules/system/theme/splash.nix)
    theme.boot.splash = true;
    # the firmware otherwise starts at 1024x768, which Plymouth skips (not the panel's own resolution), so the
    # splash had no screen until amdgpu loaded, as boot ended; at "max" it's the panel's 1920x1080
    boot.lanzaboote.settings.console-mode = "max";
    # The GeForce drives no screen here, but with fbdev=1 (NixOS's, for modesetting) its driver takes the firmware
    # framebuffer when it loads (~5 s), and the splash on it goes with it, before amdgpu (the panel's) is up.
    # Only its console framebuffer: modeset=1, PRIME offload and power management stay as they are. On the
    # command line, as kmod puts those after modprobe.d's options, so it wins.
    boot.kernelParams = [ "nvidia-drm.fbdev=0" ];

    # HP BIOS warning suppress
    boot.blacklistedKernelModules = [ "hp_bioscfg" ];
    # btop sees the geforce only with cudaSupport (libnvidia-ml), an open btop keeps it awake
    nixpkgs.overlays = [ (final: prev: { btop = prev.btop.override { cudaSupport = true; }; }) ];

    # Hybrid graphics (the `amd2nvidia-gpu-offload` module): bus IDs from lspci (01:00.0 and 06:00.0, in decimal).
    hardware.nvidia.prime = {
      amdgpuBusId = "PCI:6:0:0";
      nvidiaBusId = "PCI:1:0:0";
    };

    # omen's Realtek Bluetooth stutters on A2DP when its USB link autosuspends: keep the btusb driver and
    # the adapter itself awake (device class e0 = wireless controller).
    boot.extraModprobeConfig = ''
      options btusb enable_autosuspend=0
    '';
    services.udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="usb", ATTR{bDeviceClass}=="e0", ATTR{power/control}="on"
    '';
  };
}
