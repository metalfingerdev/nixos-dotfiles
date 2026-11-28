{ ... }:
{
  # Template for a new machine: copy this folder (docs/new-machine.md), rename `example` in all three
  # files, and fill in the values marked CHANGE. The person (account, git identity) is a module of its
  # own in modules/users/, listed in default.nix.
  flake.modules.nixos.vm = {
    imports = [ ./_hardware.nix ];
    nixpkgs.hostPlatform = "x86_64-linux";
    networking.hostName = "vm"; # CHANGE
    # The NixOS release you first install with; never change it afterwards.
    system.stateVersion = "26.05";

    # Enable the X11 windowing system.
    services.xserver.enable = true;

    # Enable the XFCE Desktop Environment.
    services.xserver.desktopManager.xfce.enable = true;

    # Configure keymap in X11
    services.xserver.xkb = {
      layout = "us";
      variant = "";
    };

    time.timeZone = "Asia/Kolkata"; # CHANGE: e.g. "Europe/Berlin"
    # Dual-booting Windows: it keeps the hardware clock in local time, so each OS shifts the other's.
    # time.hardwareClockInLocalTime = true;

    # VMware guest tools (open-vm-tools): clipboard, auto-resize, shared folders.
    # Check the option exists on your nixpkgs first:
    #   nix eval .#nixosConfigurations.vm.options.virtualisation.vmware.guest.enable.type
    virtualisation.vmware.guest.enable = true;

    # ---- VMware / vmwgfx workarounds for Hyprland. VM ONLY: never copy these into shared modules,
    # or omen would lose its GPU. ----
    # Hyprland itself runs on the VM's 3D (VM Settings > Display > Accelerate 3D graphics must be on).
    # Its clients are forced to software GL, so they hand Hyprland plain shared-memory buffers instead
    # of the DMA-BUFs it fails to import from vmwgfx (kitty/quickshell otherwise die at start).
    home-manager.sharedModules = [ {
      # quickshell is a systemd user unit, so it does not inherit Hyprland's hl.env.
      systemd.user.services.quickshell.Service.Environment = [ "LIBGL_ALWAYS_SOFTWARE=1" ];

      # Aquamarine (the compositor's backend) reads these from uwsm's env-hyprland.
      xdg.configFile."uwsm/env-hyprland".text = ''
        export AQ_NO_MODIFIERS=1
      '';

      # Loaded by hypr's monitors.lua, which runs after look.lua, so these win over it.
      xdg.configFile."hypr-host/monitors.lua".text = ''
        -- software GL for the apps Hyprland starts (kitty and the rest)
        hl.env("LIBGL_ALWAYS_SOFTWARE", "1")
        hl.config({
          cursor = { no_hardware_cursors = true },
          decoration = { blur = { enabled = false }, shadow = { enabled = false } },
          animations = { enabled = false },
        })
      '';

      # Keep the liquid-glass plugin out of the VM (its shaders are the riskiest part on a virtual GPU).
      # Harmless if the repo already leaves it out.
      home.file.".local/lib/hyprland/plugins/hyprglass.so".enable = false;
    } ];

    # Windows' EFI partition is typically 100 MB and each generation takes ~45 MB of kernel and initrd
    # there, so keep few. With a separate /boot (XBOOTLDR, docs/dual-boot.md) raise or remove this, and set
    # boot.loader.efi.efiSysMountPoint = "/efi"; boot.loader.systemd-boot.xbootldrMountPoint = "/boot";
    boot.loader.systemd-boot.configurationLimit = 3;
  };
}
