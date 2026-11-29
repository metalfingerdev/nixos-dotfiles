{ self, ... }:
{
  # awww, the wallpaper daemon. It starts with the graphical session, and the island sets images through
  # it (Wallpaper.qml); it restores the last one by itself at the next login.
  flake.modules.nixos.awww.home-manager.sharedModules = [ self.modules.homeManager.awww ];

  flake.modules.homeManager.awww = { pkgs, ... }: {
    home.packages = [ pkgs.awww ];

    systemd.user.services.awww = {
      Unit = {
        Description = "awww: the wallpaper daemon";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.awww}/bin/awww-daemon";
        Restart = "on-failure";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
