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
      # the daemon restores the last picture by running `awww restore` through sh: without awww on the unit's
      # PATH (NixOS gives user units a bare one) that failed, and every login started black until the island
      path = [ pkgs.awww ];
      serviceConfig = {
        # awww keeps every picture's decoded frames by its real path (a GIF's are hundreds of MB): those whose
        # store path is gone (an older island, an old theme) can never be shown again
        ExecStartPre = "-${pkgs.writeShellScript "awww-prune" ''
          for f in "''${XDG_CACHE_HOME:-$HOME/.cache}"/awww/*/_nix_store_*; do
            [ -e "$f" ] || continue
            h=''${f##*/_nix_store_}
            set -- /nix/store/"''${h:0:32}"-*
            [ -e "$1" ] || rm -f -- "$f"
          done
        ''}";
        ExecStart = "${pkgs.awww}/bin/awww-daemon";
        Restart = "on-failure";
      };
    };
  };
}
