{ inputs, ... }:
{
  # Optional: the island's own login screen (config/quickshell/greeter, a Quickshell program run by greetd
  # inside cage as the greeter user) in place of ly. No host takes it by default; to try it, add
  # `island-greeter` to a host's modules list (hosts/omen), and remove it to go back to ly.
  # On a VM whose GPU can't import Quickshell's DMA-BUFs (VMware/VirtualBox vmwgfx), set
  # `island-greeter.softwareGL = true;` in that host.
  flake.modules.nixos.island-greeter = { config, lib, pkgs, ... }:
    let
      # WebP is a Qt image plugin that nixpkgs' quickshell lacks (features/quickshell wraps it the same way)
      quickshell = pkgs.symlinkJoin {
        name = "quickshell-greeter";
        paths = [ pkgs.quickshell ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/quickshell \
            --prefix QT_PLUGIN_PATH : ${pkgs.qt6.qtimageformats}/${pkgs.qt6.qtbase.qtPluginPrefix}
        '';
      };
      # The accounts the greeter offers: the host's normal users, so a renamed or added account needs no edit
      # here. The first by name is the default one and owns the pictures folder.
      users = lib.attrNames (lib.filterAttrs (_: u: u.isNormalUser) config.users.users);
      user = lib.head users;
      # The session ly starts: Hyprland under UWSM. The text greeter's, and the island's default when the list below has it.
      sessionCommand = [ "uwsm" "start" "hyprland-uwsm.desktop" ];
      # Every Wayland session the system installs (what ly lists), as [{ id, name, command }]: a desktop added
      # later shows up in the greeter with no edit here. Built, not evaluated from the files, so no import-from-derivation.
      sessions = pkgs.runCommand "island-greeter-sessions.json" { nativeBuildInputs = [ pkgs.jq ]; } ''
        for f in ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions/*.desktop; do
          jq -n --arg id "$(basename "$f" .desktop)" \
                --arg name "$(sed -n 's/^Name=//p' "$f" | head -1)" \
                --arg exec "$(sed -n 's/^Exec=//p' "$f" | head -1)" \
                '{ id: $id, name: $name, command: ($exec | split(" ") | map(select(. != ""))) }'
        done | jq -s 'sort_by(.id)' > $out
      '';

      # Runs inside cage. It only runs the island greeter and counts how it ends; the way out is `entry`
      # below, because a text greeter started in here would draw into the journal, not on the screen.
      start = pkgs.writeShellScript "island-greeter" ''
        export PATH=${lib.makeBinPath [ pkgs.coreutils ]}:$PATH
        # what the greeter says goes to the journal (journalctl -b -t island-greeter): its own log
        # leaves with the greeter user's runtime folder at login
        exec 2> >(${config.systemd.package}/bin/systemd-cat -t island-greeter) 1>&2
        ${lib.optionalString config.island-greeter.softwareGL ''
          # Quickshell then hands cage plain shared-memory buffers, not DMA-BUFs the GPU can't import
          export LIBGL_ALWAYS_SOFTWARE=1
        ''}
        export GREETER_USER=${user}
        export GREETER_USERS='${builtins.toJSON users}'
        export GREETER_SESSIONS=${sessions}
        export GREETER_SESSION='${builtins.toJSON sessionCommand}'
        run=''${XDG_RUNTIME_DIR:?}
        export GREETER_READY="$run/island-greeter-ready"
        falls="$run/island-greeter-falls"
        rm -f "$GREETER_READY"
        ${quickshell}/bin/quickshell -p ${inputs.quickshell}/greeter &
        pid=$!
        for _ in $(seq 100); do
          [ -e "$GREETER_READY" ] && break
          kill -0 "$pid" 2> /dev/null || break
          sleep 0.1
        done
        if [ -e "$GREETER_READY" ]; then
          status=0
          wait "$pid" || status=$?
          case $status in
            0 | 130 | 143) rm -f "$falls" ;;
            *) echo $(( $(cat "$falls" 2> /dev/null || echo 0) + 1 )) > "$falls" ;;
          esac
          exit "$status"
        fi
        echo "island-greeter: Quickshell didn't come up" >&2
        kill "$pid" 2> /dev/null
        wait "$pid" 2> /dev/null
        echo $(( $(cat "$falls" 2> /dev/null || echo 0) + 1 )) > "$falls"
        exit 1
      '';

      # What greetd runs, straight on the VT. After two falls the text greeter takes over here, outside
      # cage, so it can draw on the screen: a bug in the island greeter can never lock you out. The count
      # lives in the greeter user's runtime folder, which goes when a login ends, so the next login starts
      # with the island greeter again.
      entry = pkgs.writeShellScript "island-greeter-entry" ''
        export PATH=${lib.makeBinPath [ pkgs.coreutils ]}:$PATH
        run=''${XDG_RUNTIME_DIR:?}
        falls="$run/island-greeter-falls"
        if [ "$(cat "$falls" 2> /dev/null || echo 0)" -ge 2 ]; then
          echo "island-greeter: it fell twice, the text greeter instead" \
            | ${config.systemd.package}/bin/systemd-cat -t island-greeter
          exec ${lib.getExe pkgs.tuigreet} --time --remember --asterisks --cmd "${lib.concatStringsSep " " sessionCommand}"
        fi
        # cage gives the greeter a Wayland session of its own, on every screen; software rendering is
        # allowed: a slow login screen beats none
        exec ${pkgs.dbus}/bin/dbus-run-session ${pkgs.coreutils}/bin/env WLR_RENDERER_ALLOW_SOFTWARE=1 ${lib.getExe pkgs.cage} -s -d -m extend -- ${start}
      '';
    in {
      options.island-greeter.softwareGL = lib.mkEnableOption "software GL for the greeter's Quickshell (for VMs whose GPU can't import its DMA-BUFs)";

      config = {
        services.displayManager.ly.enable = lib.mkForce false;
        services.greetd = {
          enable = true;
          settings.default_session = {
            command = "${entry}";
            user = "greeter";
          };
        };
        # Where the island leaves what you chose for the login screen (Settings, Lock screen): the greeter user
        # can't open your home, so the pictures are copied here, by you, with no root. Empty or missing, the
        # shipped pictures show.
        systemd.tmpfiles.rules = [ "d /var/lib/island-greeter 0755 ${user} users -" ];

        # the keyring unlocks with the login password, as it does under ly
        security.pam.services.greetd.enableGnomeKeyring = true;
      };
    };
}
