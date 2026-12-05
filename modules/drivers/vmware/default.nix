{ ... }:
{
  # A VMware guest running Hyprland on the VM's 3D (VM Settings > Display > Accelerate 3D graphics must
  # be on). Headless (no X server): time sync and shutdown from the host, but no copy/paste or drag and
  # drop; the NixOS wiki's recipe for those (headless = false and a vmware-user autostart entry) works
  # on Xorg only. Never add this to a machine with a real GPU.
  flake.modules.nixos.vmware = {
    virtualisation.vmware.guest.enable = true;

    # Hyprland's clients are forced to software GL, so they hand it plain shared-memory buffers instead
    # of the DMA-BUFs it fails to import from vmwgfx (hypr's env.lua sets it when it detects a VM).
    # quickshell is a systemd user unit, so it does not inherit Hyprland's hl.env.
    home-manager.sharedModules = [ {
      systemd.user.services.quickshell.Service.Environment = [ "LIBGL_ALWAYS_SOFTWARE=1" ];
    } ];

    # Aquamarine (the compositor's backend) reads this from uwsm's env-hyprland, before any config loads;
    # uwsm sources it from every XDG config dir, /etc/xdg included.
    environment.etc."xdg/uwsm/env-hyprland".text = ''
      export AQ_NO_MODIFIERS=1
    '';
  };
}
