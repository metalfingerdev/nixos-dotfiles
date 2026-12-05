{
  flake.modules.nixos.usb = { pkgs, ... }: {
    # Mounting USB drives and SD cards (udiskie, below, does it as they are plugged in)
    services.udisks2.enable = true;

    # Phones and newer Kindles over MTP, and network shares and trash in file managers (gvfs)
    services.gvfs.enable = true;

    environment.systemPackages = [ pkgs.libmtp pkgs.udiskie ];

    # no tray icon: with one it waits for tray.target, which nothing in this session starts
    systemd.user.services.udiskie = {
      description = "udiskie mount daemon";
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      wantedBy = [ "graphical-session.target" ];
      path = [ "/run/wrappers" "/run/current-system/sw" ];    # it opens what it mounts (xdg-open), notifies
      serviceConfig.ExecStart = "${pkgs.udiskie}/bin/udiskie --automount --notify --no-tray";
    };
  };
}
