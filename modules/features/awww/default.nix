{ self, ... }:
{
  # awww, the wallpaper daemon. It starts with the graphical session, and the island sets images through
  # it (Wallpaper.qml); it restores the last one by itself at the next login.
  # A theme's wallpaper (theme.jq), set only when the theme changes: the island hands over its palette again
  # at every login, and that mustn't replace a wallpaper picked since.
  flake.modules.nixos.awww = { pkgs, ... }: {
    imports = [ self.modules.nixos.theming ];
    theme.targets.wallpaper = {
      filter = ./theme.jq;
      file = "wallpaper";
      slots = { image = "text"; };
      reload = "${pkgs.writeShellScript "theme-wallpaper" ''
        s=''${XDG_STATE_HOME:-$HOME/.local/state}/theme
        w=$(cat "$s/current/wallpaper" 2> /dev/null) name=$(${pkgs.jq}/bin/jq -r .name "$s/current/spec.json" 2> /dev/null)
        [ "$name" != "$(cat "$s/wallpaper.theme" 2> /dev/null)" ] || exit 0
        printf '%s' "$name" > "$s/wallpaper.theme"
        [ "$w" != none ] && [ -f "$w" ] && ${pkgs.awww}/bin/awww img --transition-type fade "$w"
      ''}";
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
