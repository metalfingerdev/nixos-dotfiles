{ ... }:
{
  # The boot splash (theme.boot.splash, per host, off by default): Plymouth with a script theme of our own,
  # the NixOS snowflake in its own blues breathing on black, and a quiet boot under it, so no kernel or systemd
  # text shows. Neutral on purpose: it lives in the boot image, which can't follow a live `theme set`. No
  # driver is added to the boot image (its firmware would grow every generation's image on the EFI
  # partition): the splash draws on the firmware's framebuffer.
  flake.modules.nixos.theming = { config, lib, pkgs, ... }:
    let
      splash = pkgs.runCommand "theme-splash" { nativeBuildInputs = [ pkgs.imagemagick pkgs.librsvg ]; } ''
        d=$out/share/plymouth/themes/theme
        mkdir -p $d
        # the snowflake as NixOS draws it (its two blues), RGBA as Plymouth's own images are
        rsvg-convert -w 160 -h 160 ${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg -o flake.png
        magick flake.png PNG32:$d/logo.png
        # black; words light grey, typed dots the snowflake's light blue (#7ebae4)
        sed -e "s/@BG@/0, 0, 0/g" -e "s/@ACCENT@/0.494, 0.729, 0.894/g" -e "s/@TEXT@/0.878, 0.878, 0.878/g" \
          ${./splash/splash.script} > $d/theme.script
        cat > $d/theme.plymouth <<EOT
        [Plymouth Theme]
        Name=theme
        Description=nixos-dotfiles' boot splash: the NixOS snowflake on black
        ModuleName=script

        [script]
        ImageDir=$d
        ScriptFile=$d/theme.script
        EOT
      '';
    in
    {
      options.theme.boot.splash = lib.mkEnableOption "the boot splash, the NixOS snowflake on black (Plymouth, and a quiet boot)";
      config = lib.mkMerge [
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
