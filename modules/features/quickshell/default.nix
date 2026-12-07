{ inputs, self, ... }:
{
  flake.modules.nixos.quickshell = { config, lib, pkgs, ... }:
    let
      # Quickshell with the programs the island calls, the image plugins nixpkgs' one lacks, `calendar`, and
      # the island itself as its config (QS_CONFIG_PATH): all in the quickshell repo's flake.nix.
      quickshell = inputs.quickshell.lib.mkPackage pkgs;
      # the island's pictures at a path that outlives rebuilds (Wallpaper.qml: awww restores by path)
      assets = "/run/current-system/sw/share/island/assets";
    in
    {
      imports = [ self.modules.nixos.theming ];
      # The island's look and pictures follow the theme (theme.jq, pictures.jq): it reads both from the current
      # generation when told a theme was applied, and its palette from the spec (ThemeLink.qml there).
      theme.targets.island = {
        filter = ./theme.jq;
        file = "island.json";
        slots = {
          style = "text"; roundness = "number"; opacity = "number"; surfaceAlpha = "number"; shadow = "number";
          font = "text"; mono = "text"; liquidGlass = "text"; glassPreset = "text"; windowBlur = "number";
          islandBlur = "number"; activeOpacity = "number"; inactiveOpacity = "number"; typeScale = "number";
        };
        reload = "quickshell ipc call theme changed";
        always = true;   # it reads the palette, pictures and wallpaper too
      };
      theme.targets.pictures = {
        filter = ./pictures.jq;
        file = "pictures.json";
        slots = { lock = "text"; greeter = "text"; avatar = "text"; };
      };
      environment.systemPackages = [ quickshell ];
      environment.pathsToLink = [ "/share/island" ];          # not linked into the system profile otherwise
      environment.sessionVariables.ISLAND_ASSETS = assets;    # for a qs started by hand

      # The shell is the lock screen, the idle timer (dim, lock, suspend) and the notification
      # server, so it must come back if it falls: on a crash systemd starts it again, and it locks
      # again at once if it was locked (Lock.qml, with Hyprland's allow_session_lock_restore).
      # Apps it starts go in scopes of their own (Toggles.launch), so a restart leaves them open.
      # It starts with the graphical session; Super+R restarts it through this unit (config/hypr/modules/binds.lua).
      systemd.user.services.quickshell = {
        description = "Quickshell: the island, notifications, idle and the lock screen";
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        # NixOS gives a unit only coreutils, grep, sed and systemd on PATH; the island runs sh, ip, awww,
        # dbus-monitor... so it gets the system's, as a login shell has
        path = [ "/run/wrappers" "/run/current-system/sw" ];
        # user units don't get the shell's session variables (Generations.qml reads NIXOS_FLAKE)
        environment = {
          NIXOS_FLAKE = lib.replaceStrings [ "\${HOME}" ] [ "%h" ] config.environment.sessionVariables.NIXOS_FLAKE;
          ISLAND_ASSETS = assets;
        };
        serviceConfig = {
          # The log rule: Qt's text-input-v3 warns each time the island lets go of the keyboard with a
          # text field focused (Hyprland has moved focus away before Qt switches text input off).
          # Harmless, and it was most of the log. A pragma in shell.qml comes too late for logging.
          ExecStart = "${quickshell}/bin/quickshell --log-rules qt.qpa.wayland.textinput.warning=false";
          Restart = "on-failure";
          RestartSec = 1;
        };
      };
    };
}
