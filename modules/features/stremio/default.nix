{
  # Local streaming server (127.0.0.1:11470) that the web player at web.stremio.com connects to.
  # stremio-service is unfree (server.js), so this relies on allowUnfree from `nix` (system/core/nix.nix).
  flake.modules.nixos.stremio = { pkgs, lib, ... }: {
    environment.systemPackages = [ pkgs.stremio-service ];

    systemd.user.services.stremio-service = {
      description = "Stremio streaming server";
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      # no wantedBy: started by hand (`systemctl --user start stremio-service`), not with every login
      serviceConfig = {
        ExecStart = lib.getExe pkgs.stremio-service;
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    # stremio-service copies its .desktop into ~/.config/autostart on first run unless one exists, and
    # looks nowhere else (not /etc/xdg/autostart): own that path with a hidden entry so it never
    # autostarts. One of the few files of ours in the home folder (docs/adr/0001).
    systemd.user.tmpfiles.rules =
      let
        hidden = pkgs.writeText "com.stremio.service.desktop" ''
          [Desktop Entry]
          Type=Application
          Name=Stremio Service
          Hidden=true
        '';
      in
      [ "L+ %h/.config/autostart/com.stremio.service.desktop - - - - ${hidden}" ];
  };
}
