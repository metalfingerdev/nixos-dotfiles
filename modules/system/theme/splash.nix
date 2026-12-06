{ inputs, ... }:
{
  # The boot splash (theme.boot.splash, per host, off by default): Plymouth with a script theme of our own,
  # the logo (the NixOS snowflake, in the theme's accent) breathing on the theme's background, and a quiet
  # boot under it, so no kernel or systemd text shows. It lives in the boot image, so it follows the build's
  # default theme (theme.palette), not a live `theme set`. No driver is added to the boot image (its firmware
  # would grow every generation's image on the EFI partition): the splash draws on the firmware's framebuffer.
  flake.modules.nixos.theming = { config, lib, pkgs, ... }:
    let
      boot = "${config.theme.default}/share/theme/default/boot.json";
      # the themes' own files at build time (a theme's "./logo.png" is installed under /run/current-system)
      assets = inputs.themes.lib.mkPackage pkgs;
      splash = pkgs.runCommand "theme-splash" { nativeBuildInputs = [ pkgs.jq pkgs.imagemagick pkgs.librsvg pkgs.bc ]; } ''
        d=$out/share/plymouth/themes/theme
        mkdir -p $d
        # "#rrggbb" as Plymouth's "r, g, b" (0..1)
        rgb() { h=$(jq -r --arg k "$1" '.[$k] | ltrimstr("#")' ${boot}); printf '%.3f, %.3f, %.3f' $(for i in 0 2 4; do echo "scale=3; $((16#''${h:$i:2})) / 255" | bc; done); }
        logo=$(jq -r .logo ${boot} | sed 's|^/run/current-system/sw/share/backgrounds/themes|${assets}/share/backgrounds/themes|')
        if [ -n "$logo" ] && [ -f "$logo" ]; then
          magick "$logo" -resize 160x160 PNG32:$d/logo.png
        else
          # the white snowflake, recoloured with the accent (its shape kept, as alpha); RGBA, as Plymouth's own are
          rsvg-convert -w 160 -h 160 ${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake-white.svg -o white.png
          magick white.png -fill "$(jq -r .accent ${boot})" -colorize 100 PNG32:$d/logo.png
        fi
        sed -e "s/@BG@/$(rgb background)/g" -e "s/@ACCENT@/$(rgb accent)/g" -e "s/@TEXT@/$(rgb text)/g" \
          ${./splash/splash.script} > $d/theme.script
        cat > $d/theme.plymouth <<EOT
        [Plymouth Theme]
        Name=theme
        Description=nixos-dotfiles' boot splash, in the default theme's colours
        ModuleName=script

        [script]
        ImageDir=$d
        ScriptFile=$d/theme.script
        EOT
      '';
    in
    {
      options.theme.boot.splash = lib.mkEnableOption "the boot splash in the default theme's colours (Plymouth, and a quiet boot)";
      config = lib.mkMerge [
        {
          theme.targets.boot = {
            filter = ./splash/boot.jq;
            file = "boot.json";
            slots = { background = "colour"; accent = "colour"; text = "colour"; logo = "text"; };
          };
        }
        (lib.mkIf config.theme.boot.splash {
          boot.plymouth = {
            enable = true;
            theme = "theme";
            themePackages = [ splash ];
            # the firmware's framebuffer from the start: Plymouth otherwise skips simpledrm until its 8 s
            # device timeout, waiting for a GPU driver the boot image doesn't have, and quits before either
            extraConfig = "UseSimpledrm=1";
          };
          # quiet: only errors from the kernel, none of systemd's start-up lines unless something is slow
          # (Plymouth adds `splash` itself)
          boot.consoleLogLevel = 3;
          # no text on the console, so it never takes over the screen between pictures: systemd's status lines
          # (shown for a slow job otherwise) off, the cursor hidden. Plymouth's own log is `plymouth.debug`, which
          # prints onto tty1: for a boot that needs looking into only.
          boot.kernelParams = [ "quiet" "udev.log_level=3" "rd.udev.log_level=3" "systemd.show_status=false"
                                "rd.systemd.show_status=false" "vt.global_cursor_default=0" ];
          # Plymouth leaves its last frame up when it quits, and the greeter draws over it: no console between
          # them. If it ever stalls quitting, the login screen waits seconds, not systemd's 90.
          systemd.services.plymouth-quit.serviceConfig = {
            ExecStart = [ "" "-${config.boot.plymouth.package}/bin/plymouth quit --retain-splash" ];
            TimeoutStartSec = 5;
          };
          systemd.services.plymouth-quit-wait.serviceConfig.TimeoutStartSec = 8;
        })
      ];
    };
}
