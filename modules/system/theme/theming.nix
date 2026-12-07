{ inputs, ... }:
{
  # The theme engine (docs/adr/0002-theming.md, 0003-theme-specs-and-generations.md). A palette is the island's roles as JSON; the themes are
  # the themes repo's theme.json files. Each feature that can be themed declares a target beside it: a jq
  # filter (palette in, the app's colour file out), where the app reads that file, and how to reload it.
  # The same filters run twice: here at build time on `theme.palette` (the baked default every wrapper
  # carries), and in the `theme` command at run time on whatever palette is picked, into
  # ~/.local/state/theme. One renderer, so the two can't drift.
  flake.modules.nixos.theming = { config, lib, pkgs, ... }:
    let
      cfg = config.theme;
      # the themes repo: themes/<name>/theme.json each (read for the option's names and the default's roles)
      shipped = inputs.themes.lib.themes;
      targets = lib.mapAttrsToList
        (name: t: { inherit name; inherit (t) file path mode reload prepare slots always; filter = "${t.filter}"; })
        cfg.targets;
      targetsJson = pkgs.writeText "theme-targets.json" (builtins.toJSON targets);
      # What rendering needs, without prepare/reload: vscode's prepare names a package built from the
      # rendered default, which would make the default depend on itself.
      renderJson = pkgs.writeText "theme-render-targets.json"
        (builtins.toJSON (map (t: { inherit (t) name file filter slots; }) targets));
      # The engine (engine.sh): one resolver and one renderer for the build and the `theme` command.
      engine = pkgs.writeShellApplication {
        name = "theme-engine";
        runtimeInputs = [ pkgs.jq pkgs.coreutils ];
        text = ''
          export THEME_LIB=${./jq} THEME_RESOLVE=${./resolve.jq}
        '' + builtins.readFile ./engine.sh;
      };
      # Shipped themes: the themes repo's theme.json files, theme.themes merged over them (a shipped name tunes
      # that theme, a new one with `extends` is a new theme). Merged by jq, not Nix, so roles keep their file's
      # order (the nvim target writes them in it). A value starting with "./" is a file of that theme's folder,
      # resolved per file before any merge, so a theme extending another keeps the other's pictures.
      overrides = pkgs.writeText "theme-overrides.json"
        (builtins.toJSON (lib.mapAttrs (_: t: lib.filterAttrs (_: v: v != null && v != { }) t) cfg.themes));
      themesJson = pkgs.runCommand "themes.json" { nativeBuildInputs = [ pkgs.jq ]; } ''
        for f in ${inputs.themes}/themes/*/theme.json; do
          n=$(basename "$(dirname "$f")")
          jq --arg n "$n" --arg dir "${inputs.themes.lib.dir "$n"}" \
            '{($n): (del(.packages, .fonts)
               | if .roles then .roles = ({label: .label} + .roles) else . end
               | (if .apps then .apps |= walk(if type == "string" and startswith("./") then $dir + .[1:] else . end) else . end)
               | (if .tokens.pictures then .tokens.pictures |= map_values(if startswith("./") then $dir + .[1:] else . end) else . end))}' "$f"
        done | jq -s --slurpfile o ${overrides} 'add * $o[0]' > $out
      '';
      # The baked default (theme.palette), and every shipped theme resolved and rendered through every target:
      # a theme or filter that fails, or renders nothing, fails the build, not a live switch.
      rendered = pkgs.runCommand "theme-default" { nativeBuildInputs = [ pkgs.jq engine ]; } ''
        export THEME_DEFAULT_NAME=${cfg.palette}
        # the default, laid out as a generation (the seed of ~/.local/state/theme/current)
        d=$out/share/theme/default
        mkdir -p $d $out/share/theme/themes
        jq -n --arg n ${cfg.palette} '{name: $n}' > payload.json
        theme-engine resolve ${themesJson} payload.json ${renderJson} > spec.json
        theme-engine render ${renderJson} spec.json $d
        cp spec.json $d/spec.json
        cp ${themesJson} $out/share/theme/themes.json
        for n in $(jq -r 'keys[]' ${themesJson}); do
          jq --arg n "$n" '.[$n]' ${themesJson} > "$out/share/theme/themes/$n.json"
          if [ "$n" = _generated ]; then jq '.palette' $d/spec.json > p.json
          else jq -n --arg n "$n" '{name: $n}' > p.json; fi
          theme-engine resolve ${themesJson} p.json ${renderJson} > s.json
          theme-engine check ${renderJson} s.json
          theme-engine render ${renderJson} s.json "check/$n"
        done
      '';
      theme = pkgs.writeShellApplication {
        name = "theme";
        runtimeInputs = with pkgs; [ jq coreutils procps systemd util-linux engine ];
        text = ''
          export THEME_TARGETS=''${THEME_TARGETS:-${targetsJson}} THEME_THEMES=''${THEME_THEMES:-${themesJson}}
          export THEME_DEFAULT=${rendered}/share/theme/default THEME_DEFAULT_NAME=${cfg.palette}
          export THEME_KEEP=''${THEME_KEEP:-${toString cfg.keep}}
        '' + builtins.readFile ./theme.sh;
      };
      # Tweaks for a target or slot nobody declared: a warning at evaluation, naming theme, app and slot.
      unknown = lib.concatLists (lib.mapAttrsToList (theme: t: lib.concatLists (lib.mapAttrsToList (app: slots:
        if !(cfg.targets ? ${app}) then [ "theme.themes.${theme}.apps.${app}: no such theme target" ]
        else map (slot: "theme.themes.${theme}.apps.${app}.${slot}: ${app} has no such slot")
          (lib.filter (slot: !(cfg.targets.${app}.slots ? ${slot})) (lib.attrNames slots))) t.apps)) cfg.themes);
    in
    {
      options.theme = {
        palette = lib.mkOption {
          type = lib.types.enum (lib.attrNames shipped);
          default = "mocha";
          description = "The theme every app is built with, from the themes repo.";
        };
        themes = lib.mkOption {
          default = { };
          description = "Shipped themes and their tweaks. A name that matches a theme of the themes repo tunes it; a new one extends another (docs/adr/0003).";
          type = lib.types.attrsOf (lib.types.submodule {
            options = {
              label = lib.mkOption { type = lib.types.nullOr lib.types.str; default = null; description = "Its name in lists."; };
              extends = lib.mkOption { type = lib.types.nullOr lib.types.str; default = null; description = "The theme it starts from."; };
              roles = lib.mkOption { type = lib.types.nullOr (lib.types.attrsOf (lib.types.either lib.types.str lib.types.bool)); default = null; description = "A whole palette (the 14 roles and dark) replacing its own, as a recolour from the island's accent or wallpaper exports."; };
              source = lib.mkOption { type = lib.types.nullOr lib.types.str; default = null; description = "Where its roles came from (accent, wallpaper), for the island."; };
              palette = lib.mkOption { type = lib.types.attrsOf lib.types.str; default = { }; description = "Role overrides: #rrggbb, @role or mix(a,b,t)."; };
              tokens = lib.mkOption { type = lib.types.attrs; default = { }; description = "Token values (docs/theming-contract.md §2), merged over the theme's."; };
              apps = lib.mkOption {
                type = lib.types.attrsOf (lib.types.attrsOf (lib.types.oneOf [ lib.types.str lib.types.int lib.types.float ]));
                default = { };
                description = "Per target, slot tweaks: a colour (#rrggbb, @role or mix(a,b,t)), a number or text, as the slot says (theme slots lists them).";
              };
            };
          });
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
                default = "~/.local/state/theme/current/${config.file}";
                description = "Where the app reads its file (~ is the home folder); by default straight from the current generation.";
              };
              mode = lib.mkOption {
                type = lib.types.enum [ "link" "copy" ];
                default = "link";
                description = "How `path` gets the current generation's file: a link (kept by tmpfiles), or a copy made on every switch, for apps that can't follow one (another user, a watcher on the file itself).";
              };
              reload = lib.mkOption { type = lib.types.str; default = ""; description = "Shell line that makes running copies re-read it."; };
              always = lib.mkOption { type = lib.types.bool; default = false; description = "Reload on every switch, not only when its file changed (it reads other files of the generation too)."; };
              prepare = lib.mkOption { type = lib.types.str; default = ""; description = "Shell line run before the live file is written (e.g. install what reads it)."; };
              slots = lib.mkOption {
                # a list is all colours, the common case
                type = lib.types.coercedTo (lib.types.listOf lib.types.str) (l: lib.genAttrs l (_: "colour"))
                  (lib.types.attrsOf (lib.types.enum [ "colour" "number" "text" ]));
                default = { };
                description = "What a theme may tweak for this app, and each one's kind: colour (#hex, @role, mix), number or text.";
              };
            };
          }));
        };
        defaultTokens = lib.mkOption {
          type = lib.types.attrs;
          readOnly = true;
          default = lib.recursiveUpdate (shipped.${cfg.palette}.tokens or { }) (cfg.themes.${cfg.palette}.tokens or { });
          description = "The default theme's tokens (the themes repo's, then theme.themes'; not what it extends), for settings fixed at build time (docs/theming-contract.md).";
        };
        keep = lib.mkOption { type = lib.types.ints.unsigned; default = 5; description = "Generations kept besides the current and previous one."; };
        colours = lib.mkOption {
          type = lib.types.attrs;
          readOnly = true;
          default = shipped.${cfg.palette}.roles;
          description = "The default palette's roles, for settings fixed at build time (dark or light).";
        };
        default = lib.mkOption {
          type = lib.types.package;
          readOnly = true;
          default = rendered;
          description = "Every target rendered with `palette`, in share/theme/default/: what the wrappers include.";
        };
      };

      config = {
        warnings = unknown;
        environment.systemPackages = [ theme rendered ];
        # a rebuild that changed how a theme renders re-renders the current one at the next login (theme refresh)
        systemd.user.services.theme-refresh = {
          description = "Render the current theme again if the build changed";
          wantedBy = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];
          # its reloads call hyprctl, dconf and quickshell, as a login shell has them
          path = [ "/run/wrappers" "/run/current-system/sw" ];
          serviceConfig = { Type = "oneshot"; ExecStart = "${theme}/bin/theme refresh"; };
        };
        environment.pathsToLink = [ "/share/theme" ];
        # ~/.local/state/theme/current starts at the build's default (a path that follows rebuilds) and is only
        # created when missing; the paths apps read as a link always point into it
        systemd.user.tmpfiles.rules = [ "L %h/.local/state/theme/current - - - - /run/current-system/sw/share/theme/default" ]
          ++ lib.concatMap (t: let p = lib.replaceStrings [ "~" ] [ "%h" ] t.path; in
            lib.optional (t.mode == "link" && p != "%h/.local/state/theme/current/${t.file}")
              "L+ ${p} - - - - %h/.local/state/theme/current/${t.file}")
          targets;
      };
    };
}
