{ inputs, ... }:
{
  # The theme engine (docs/adr/0002-theming.md). A palette is the island's roles as JSON; the presets are
  # the quickshell repo's palettes.json. Each feature that can be themed declares a target beside it: a jq
  # filter (palette in, the app's colour file out), where the app reads that file, and how to reload it.
  # The same filters run twice: here at build time on `theme.palette` (the baked default every wrapper
  # carries), and in the `theme` command at run time on whatever palette is picked, into
  # ~/.local/state/theme. One renderer, so the two can't drift.
  flake.modules.nixos.theming = { config, lib, pkgs, ... }:
    let
      cfg = config.theme;
      palettes = "${inputs.quickshell}/palettes.json";
      presets = builtins.fromJSON (builtins.readFile palettes);
      lib' = ./jq;
      targets = lib.mapAttrsToList (name: t: { inherit name; inherit (t) file path seed reload prepare; filter = "${t.filter}"; })
        cfg.targets;
      targetsJson = pkgs.writeText "theme-targets.json" (builtins.toJSON targets);
      defaultPalette = pkgs.writeText "palette.json" (builtins.toJSON presets.${cfg.palette});
      # Every target rendered with the default palette; also every preset through every filter, so a
      # filter that fails on any palette fails the build, not a live switch.
      rendered = pkgs.runCommand "theme-default" { nativeBuildInputs = [ pkgs.jq ]; } ''
        mkdir -p $out/share/theme
        cp ${defaultPalette} $out/share/theme/palette.json
        ${lib.concatMapStrings (t: ''
          jq -r -L ${lib'} -f ${t.filter} ${defaultPalette} > $out/share/theme/${t.file}
          for p in $(jq -r 'keys[]' ${palettes}); do
            got=$(jq -c --arg p "$p" '.[$p]' ${palettes} | jq -r -L ${lib'} -f ${t.filter})
            [ -n "$got" ] || { echo "theme: ${t.name} renders nothing for $p" >&2; exit 1; }
          done
        '') targets}
      '';
      theme = pkgs.writeShellApplication {
        name = "theme";
        runtimeInputs = with pkgs; [ jq coreutils procps systemd ];
        text = ''
          state="''${XDG_STATE_HOME:-$HOME/.local/state}/theme"
          targets=${targetsJson}
          palettes=${palettes}
          where() { case $1 in \~/*) echo "$HOME/''${1#\~/}" ;; *) echo "$1" ;; esac; }
          # tell a running island to take this preset (it then hands its palette back); fails without one
          island() { [ -n "''${THEME_NO_ISLAND:-}" ] && return 1; out=$(quickshell ipc call island palette "$1" 2> /dev/null) && [ -z "$out" ]; }
          reload() {
            jq -r '.[].reload | select(. != "")' "$targets" | while read -r cmd; do sh -c "$cmd" > /dev/null 2>&1 || true; done
          }
          apply() {  # a palette file: render every target into place (atomically), keep it, reload
            jq -e '.surface and .primary and .text' "$1" > /dev/null || { echo "theme: not a palette" >&2; exit 1; }
            mkdir -p "$state"
            jq -c '.[]' "$targets" | while read -r t; do
              prep=$(jq -r .prepare <<< "$t")
              [ -z "$prep" ] || sh -c "$prep" > /dev/null 2>&1 || true
              dest=$(where "$(jq -r .path <<< "$t")")
              mkdir -p "$(dirname "$dest")"
              jq -r -L ${lib'} -f "$(jq -r .filter <<< "$t")" "$1" > "$dest.tmp"
              mv -f "$dest.tmp" "$dest"
            done
            cp "$1" "$state/palette.json.tmp" && mv -f "$state/palette.json.tmp" "$state/palette.json"
            reload
          }
          case ''${1:-} in
            set)
              [ -n "''${2:-}" ] || { echo "usage: theme set <palette> | theme set - (a palette on stdin)" >&2; exit 1; }
              tmp=$(mktemp)
              trap 'rm -f "$tmp"' EXIT
              if [ "$2" = - ]; then cat > "$tmp"
              else
                jq -e --arg p "$2" '.[$p]' "$palettes" > "$tmp" || { echo "theme: no palette $2 (theme list)" >&2; exit 1; }
                # the island decides while it runs: it takes the preset and hands its palette back (apply)
                island "$2" && exit 0
              fi
              apply "$tmp" ;;
            apply)
              [ -n "''${2:-}" ] || { echo "usage: theme apply <palette file> | theme apply -" >&2; exit 1; }
              if [ "$2" = - ]; then
                tmp=$(mktemp)
                trap 'rm -f "$tmp"' EXIT
                cat > "$tmp"
                apply "$tmp"
              else
                apply "$2"
              fi ;;
            reset)   # back to the build's default: the live files go, the seeded links come back
              island ${cfg.palette} || true
              jq -r '.[].path' "$targets" | while read -r p; do rm -f "$(where "$p")"; done
              rm -f "$state/palette.json"
              systemd-tmpfiles --user --create > /dev/null 2>&1 || true
              reload ;;
            get) cat "$state/palette.json" 2> /dev/null || cat ${rendered}/share/theme/palette.json ;;
            list) jq -r 'keys[]' "$palettes" ;;
            *) echo "usage: theme set <palette>|- , theme apply <file>|- , theme reset, theme get, theme list" >&2; exit 1 ;;
          esac
        '';
      };
    in
    {
      options.theme = {
        palette = lib.mkOption {
          type = lib.types.enum (lib.attrNames presets);
          default = "teal";
          description = "The palette every app is built with, from the quickshell repo's palettes.json.";
        };
        targets = lib.mkOption {
          default = { };
          description = "Apps the theme reaches: a jq filter each, beside the feature that declares it.";
          type = lib.types.attrsOf (lib.types.submodule ({ name, config, ... }: {
            options = {
              filter = lib.mkOption { type = lib.types.path; description = "jq filter: palette JSON in, the app's colour file out."; };
              file = lib.mkOption { type = lib.types.str; default = name; description = "Its name in the baked default (share/theme/)."; };
              path = lib.mkOption {
                type = lib.types.str;
                default = "~/.local/state/theme/${config.file}";
                description = "Where the app reads the live file (~ is the home folder).";
              };
              seed = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Link `path` to the baked default while nothing is there, for apps that read only that one path.";
              };
              reload = lib.mkOption { type = lib.types.str; default = ""; description = "Shell line that makes running copies re-read it."; };
              prepare = lib.mkOption { type = lib.types.str; default = ""; description = "Shell line run before the live file is written (e.g. install what reads it)."; };
            };
          }));
        };
        colours = lib.mkOption {
          type = lib.types.attrs;
          readOnly = true;
          default = presets.${cfg.palette};
          description = "The default palette's roles, for settings fixed at build time (dark or light).";
        };
        default = lib.mkOption {
          type = lib.types.package;
          readOnly = true;
          default = rendered;
          description = "Every target rendered with `palette`, in share/theme/: what the wrappers include.";
        };
      };

      config = {
        environment.systemPackages = [ theme rendered ];
        environment.pathsToLink = [ "/share/theme" ];
        # a path that outlives rebuilds and always holds the current default
        systemd.user.tmpfiles.rules = lib.concatMap
          (t: lib.optional t.seed "L ${lib.replaceStrings [ "~" ] [ "%h" ] t.path} - - - - /run/current-system/sw/share/theme/${t.file}")
          targets;
      };
    };
}
