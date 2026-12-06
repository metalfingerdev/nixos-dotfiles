{ inputs, self, ... }:
{
  # Optional: the island's own login screen (config/quickshell/greeter, a Quickshell program run by greetd
  # inside cage as the greeter user) in place of ly. A host takes it by adding
  # `greeter` to its modules list (omen and vm do), and removes it to go back to ly.
  # On a VM whose GPU can't import Quickshell's DMA-BUFs (VMware/VirtualBox vmwgfx), set
  # `greeter.softwareGL = true;` in that host.
  flake.modules.nixos.greeter = { config, lib, pkgs, ... }:
    let
      # the island's quickshell (WebP plugin for the GIFs and all), as features/quickshell runs it
      quickshell = inputs.quickshell.lib.mkPackage pkgs;
      # The accounts the greeter offers: the host's normal users, so a renamed or added account needs no edit
      # here. The first by name is the default one and owns the pictures folder.
      users = lib.attrNames (lib.filterAttrs (_: u: u.isNormalUser) config.users.users);
      user = lib.head users;
      # The session ly starts: Hyprland under UWSM. The text greeter's, and the island's default when the list below has it.
      sessionCommand = [ "uwsm" "start" "hyprland-uwsm.desktop" ];
      # Every session the island greeter starts goes through this: when the greeter has faded out, the console
      # under it would show the session's start-up messages (uwsm's) until Hyprland is up. Cleared, cursor
      # hidden, and those messages in the journal (journalctl -b -t session) instead.
      quiet = pkgs.writeShellScript "session" ''
        printf '\033[2J\033[H\033[?25l'
        exec ${config.systemd.package}/bin/systemd-cat -t session "$@"   # as uwsm's README starts it
      '';
      # Every Wayland session the system installs (what ly lists), as [{ id, name, command }]: a desktop added
      # later shows up in the greeter with no edit here. Built, not evaluated from the files, so no import-from-derivation.
      sessions = pkgs.runCommand "greeter-sessions.json" { nativeBuildInputs = [ pkgs.jq ]; } ''
        for f in ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions/*.desktop; do
          jq -n --arg id "$(basename "$f" .desktop)" \
                --arg name "$(sed -n 's/^Name=//p' "$f" | head -1)" \
                --arg exec "$(sed -n 's/^Exec=//p' "$f" | head -1)" \
                --arg quiet ${quiet} \
                '{ id: $id, name: $name, command: ([$quiet] + ($exec | split(" ") | map(select(. != "")))) }'
        done | jq -s 'sort_by(.id)' > $out
      '';

      # Runs inside cage. It only runs the island greeter and counts how it ends; the way out is `entry`
      # below, because a text greeter started in here would draw into the journal, not on the screen.
      start = pkgs.writeShellScript "greeter" ''
        export PATH=${lib.makeBinPath [ pkgs.coreutils ]}:$PATH
        # what the greeter says goes to the journal (journalctl -b -t greeter): its own log
        # leaves with the greeter user's runtime folder at login
        exec 2> >(${config.systemd.package}/bin/systemd-cat -t greeter) 1>&2
        ${lib.optionalString config.greeter.softwareGL ''
          # Quickshell then hands cage plain shared-memory buffers, not DMA-BUFs the GPU can't import
          export LIBGL_ALWAYS_SOFTWARE=1
        ''}
        export GREETER_USER=${user}
        export GREETER_USERS='${builtins.toJSON users}'
        export GREETER_SESSIONS=${sessions}
        export GREETER_SESSION='${builtins.toJSON ([ "${quiet}" ] ++ sessionCommand)}'
        export GREETER_PALETTE=${config.theme.default}/share/theme/default/greeter.json
        # the theme's cursor, as the desktop has it (the desktop target copies its settings here; the build's
        # default until the first switch): cage and the greeter draw it
        look=/var/lib/greeter/desktop.json
        [ -r "$look" ] || look=${config.theme.default}/share/theme/default/desktop.json
        XCURSOR_THEME=$(${pkgs.jq}/bin/jq -r .cursor "$look") XCURSOR_SIZE=$(${pkgs.jq}/bin/jq -r .cursorSize "$look")
        export XCURSOR_THEME XCURSOR_SIZE XCURSOR_PATH=/run/current-system/sw/share/icons
        run=''${XDG_RUNTIME_DIR:?}
        export GREETER_READY="$run/greeter-ready"
        falls="$run/greeter-falls"
        fell() { echo $(( $(cat "$falls" 2> /dev/null || echo 0) + 1 )) > "$falls"; }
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
            *) fell ;;
          esac
          exit "$status"
        fi
        echo "greeter: Quickshell didn't come up" >&2
        kill "$pid" 2> /dev/null
        wait "$pid" 2> /dev/null
        fell
        exit 1
      '';

      # What greetd runs, straight on the VT. After two falls the text greeter takes over here, outside
      # cage, so it can draw on the screen: a bug in the island greeter can never lock you out. The count
      # lives in the greeter user's runtime folder, which goes when a login ends, so the next login starts
      # with the island greeter again.
      entry = pkgs.writeShellScript "greeter-entry" ''
        export PATH=${lib.makeBinPath [ pkgs.coreutils ]}:$PATH
        run=''${XDG_RUNTIME_DIR:?}
        falls="$run/greeter-falls"
        if [ "$(cat "$falls" 2> /dev/null || echo 0)" -ge 2 ]; then
          echo "greeter: it fell twice, the text greeter instead" \
            | ${config.systemd.package}/bin/systemd-cat -t greeter
          exec ${lib.getExe pkgs.tuigreet} --time --remember --asterisks --cmd "${lib.concatStringsSep " " sessionCommand}"
        fi
        # Started as early as it can be (no Type=idle below), so the panel's own driver may not be up yet: the
        # firmware's framebuffer it would start on goes when that driver loads. Wait (10 s at most) for a
        # connected screen on a card with a real driver.
        for _ in $(seq 100); do
          for st in /sys/class/drm/card*-*/status; do
            [ "$(cat "$st" 2> /dev/null)" = connected ] || continue
            c=''${st%%-*}
            [ "$(basename "$(readlink -f "$c/device/driver")")" != simple-framebuffer ] && break 2
          done
          sleep 0.1
        done
        # what cage and dbus say goes to the journal: printed on tty1, the console would show between the pictures
        exec > >(${config.systemd.package}/bin/systemd-cat -t greeter) 2>&1
        # cage gives the greeter a Wayland session of its own, on every screen; software rendering is
        # allowed: a slow login screen beats none
        exec ${pkgs.dbus}/bin/dbus-run-session ${pkgs.coreutils}/bin/env WLR_RENDERER_ALLOW_SOFTWARE=1 ${lib.getExe pkgs.cage} -s -d -m extend -- ${start}
      '';
    in {
      imports = [ self.modules.nixos.theming ];
      options.greeter.softwareGL = lib.mkEnableOption "software GL for the greeter's Quickshell (for VMs whose GPU can't import its DMA-BUFs)";

      config = {
        # the login screen's accent and red follow the theme (theme.jq); the greeter user reads this folder
        # the desktop's settings (its cursor) where the greeter user can read them, copied on every switch; the
        # desktop's own reload still reads them from the current generation
        theme.targets.desktop = { path = "/var/lib/greeter/desktop.json"; mode = "copy"; };
        theme.targets.greeter = { filter = ./theme.jq; file = "greeter.json"; path = "/var/lib/greeter/palette.json"; mode = "copy"; slots = [ "primary" "onPrimary" "bad" ]; };
        services.displayManager.ly.enable = false;
        # NixOS makes greetd Type=idle, held back until boot's other jobs settle (up to 5 s here: the network),
        # so boot messages can't print over a text greeter; with a quiet boot there are none
        systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";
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
        systemd.tmpfiles.rules = [ "d /var/lib/greeter 0755 ${user} users -" ];

        # the keyring unlocks with the login password, as it does under ly
        security.pam.services.greetd.enableGnomeKeyring = true;
      };
    };
}
