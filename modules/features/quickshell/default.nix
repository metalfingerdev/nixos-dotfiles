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
      # The island's look follows the theme (theme.jq): its shape, glass and fonts, merged into the settings
      # it watches; the island takes the palette itself.
      theme.targets.island = {
        filter = ./theme.jq;
        file = "island.json";
        slots = {
          style = "text"; roundness = "number"; opacity = "number"; surfaceAlpha = "number"; shadow = "number";
          font = "text"; mono = "text"; liquidGlass = "text"; glassPreset = "text"; windowBlur = "number";
          islandBlur = "number"; activeOpacity = "number"; inactiveOpacity = "number";
        };
        reload = let jq = "${pkgs.jq}/bin/jq"; in ''
          f=''${XDG_CONFIG_HOME:-$HOME/.config}/island/settings.json; t=''${XDG_STATE_HOME:-$HOME/.local/state}/theme/current/island.json
          mkdir -p "$(dirname "$f")"; [ -s "$f" ] || echo '{}' > "$f"
          ${jq} -s '.[0] * .[1]' "$f" "$t" > "$f.tmp" && mv "$f.tmp" "$f"
        '';
      };
      theme.targets.pictures = {
        filter = ./pictures.jq;
        file = "pictures.json";
        slots = { lock = "text"; greeter = "text"; avatar = "text"; };
        reload = let jq = "${pkgs.jq}/bin/jq"; in ''
          s=''${XDG_STATE_HOME:-$HOME/.local/state}/theme; f=''${XDG_CONFIG_HOME:-$HOME/.config}/island/settings.json
          name=$(${jq} -r .name "$s/current/spec.json" 2> /dev/null)
          [ "$name" != "$(cat "$s/pictures.theme" 2> /dev/null)" ] || exit 0
          printf '%s' "$name" > "$s/pictures.theme"
          mkdir -p "$(dirname "$f")"; [ -s "$f" ] || echo '{}' > "$f"
          ${jq} -s '.[0] * .[1]' "$f" "$s/current/pictures.json" > "$f.tmp" && mv "$f.tmp" "$f"
        '';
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
