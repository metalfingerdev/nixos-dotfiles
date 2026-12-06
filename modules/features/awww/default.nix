{ self, ... }:
{
  # awww, the wallpaper daemon. It starts with the graphical session, and the island sets images through
  # it (Wallpaper.qml); it restores the last one by itself at the next login.
  # A theme's wallpaper (theme.jq): the island puts it up when the theme is applied (ThemeLink.qml there).
  flake.modules.nixos.awww = { pkgs, ... }: {
    imports = [ self.modules.nixos.theming ];
    theme.targets.wallpaper = {
      filter = ./theme.jq;
      file = "wallpaper.json";
      slots = { image = "text"; };
    };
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
