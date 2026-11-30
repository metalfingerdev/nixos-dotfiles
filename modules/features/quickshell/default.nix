{ inputs, self, ... }:
{
  flake.modules.nixos.quickshell.home-manager.sharedModules = [ self.modules.homeManager.quickshell ];

  flake.modules.homeManager.quickshell = { config, pkgs, ... }:
    let
      # Quickshell with the programs the island calls, the image plugins nixpkgs' one lacks and
      # `island-calendar`: all listed in the quickshell repo's flake.nix.
      quickshell = inputs.quickshell.lib.mkPackage pkgs;
    in
    {
      home.file.".config/quickshell".source = inputs.quickshell;
      home.packages = [ quickshell ];

      # The shell is the lock screen, the idle timer (dim, lock, suspend) and the notification
      # server, so it must come back if it falls: on a crash systemd starts it again, and it locks
      # again at once if it was locked (Lock.qml, with Hyprland's allow_session_lock_restore).
      # Apps it starts go in scopes of their own (Toggles.launch), so a restart leaves them open.
      # It starts with the graphical session; Super+R restarts it through this unit (config/hypr/modules/binds.lua).
      systemd.user.services.quickshell = {
        Unit = {
          Description = "Quickshell: the island, notifications, idle and the lock screen";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Service = {
          # The log rule: Qt's text-input-v3 warns each time the island lets go of the keyboard with a
          # text field focused (Hyprland has moved focus away before Qt switches text input off).
          # Harmless, and it was most of the log. A pragma in shell.qml comes too late for logging.
          ExecStart = "${quickshell}/bin/quickshell --log-rules qt.qpa.wayland.textinput.warning=false";
          Restart = "on-failure";
          RestartSec = 1;
          # user units don't get the shell's session variables (Generations.qml reads it)
          Environment = [ "NIXOS_FLAKE=${config.home.sessionVariables.NIXOS_FLAKE}" ];
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
