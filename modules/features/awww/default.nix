{
  # awww, the wallpaper daemon. It starts with the graphical session, and the island sets images through
  # it (Wallpaper.qml); it restores the last one by itself at the next login.
  flake.modules.nixos.awww = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.awww ];

    systemd.user.services.awww = {
      description = "awww: the wallpaper daemon";
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      wantedBy = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.awww}/bin/awww-daemon";
        Restart = "on-failure";
      };
    };
  };
}
