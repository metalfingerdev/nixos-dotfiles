{ self, ... }:
{
  # GTK apps (Thunar, Blueman, pavucontrol and libadwaita ones) in the theme's colours, with Adwaita icons,
  # the fonts of fonts.nix and the cursor of cursor.nix: /etc/gtk-*/settings.ini, and the system dconf
  # database, which GTK 4 and libadwaita read through the settings portal. GTK 3 uses adw-gtk3, libadwaita's
  # look for GTK 3, because Adwaita's GTK 3 colours are compiled in and no gtk.css can reach them.
  # The colours are theme targets: gtk.css in ~/.config/gtk-{3,4}.0, the one place GTK reads it (read at
  # app start; libadwaita switches dark and light live through color-scheme).
  flake.modules.nixos.gtk = { config, lib, pkgs, ... }:
    let
      dark = config.theme.colours.dark;
      settings = lib.generators.toINI { } {
        Settings = {
          gtk-theme-name = if dark then "adw-gtk3-dark" else "adw-gtk3";
          gtk-application-prefer-dark-theme = dark;
          gtk-cursor-theme-name = "macOS";
          gtk-cursor-theme-size = 24;
          gtk-font-name = "Inter 11";
          gtk-icon-theme-name = "Adwaita";
        };
      };
      # libadwaita's names as colour slots, and `colours = "off"` for a theme that brings its own GTK theme
      colours = lib.genAttrs adw (_: "colour") // { colours = "text"; };
      desktopReload = pkgs.writeShellScript "theme-desktop" ''
        f=''${XDG_STATE_HOME:-$HOME/.local/state}/theme/current/desktop.json
        [ -f "$f" ] || exit 0
        get() { ${pkgs.jq}/bin/jq -r ".$1" "$f"; }
        set() { ${pkgs.dconf}/bin/dconf write "/org/gnome/desktop/interface/$1" "$2"; }
        set gtk-theme "'$(get gtk)'"
        set icon-theme "'$(get icons)'"
        set cursor-theme "'$(get cursor)'"
        set cursor-size "$(get cursorSize)"
        set font-name "'$(get font)'"
        set monospace-font-name "'$(get mono)'"
        set document-font-name "'$(get document)'"
        set color-scheme "'$(get scheme)'"
        hyprctl setcursor "$(get cursor)" "$(get cursorSize)" > /dev/null 2>&1 || true
      '';
      # libadwaita's colour names (colour.jq's adw), each a slot of both GTK targets
      adw = [
        "window_bg_color" "window_fg_color" "view_bg_color" "view_fg_color" "headerbar_bg_color"
        "headerbar_fg_color" "headerbar_border_color" "headerbar_backdrop_color" "sidebar_bg_color"
        "sidebar_fg_color" "card_bg_color" "card_fg_color" "popover_bg_color" "popover_fg_color"
        "dialog_bg_color" "dialog_fg_color" "accent_bg_color" "accent_fg_color" "accent_color"
        "destructive_bg_color" "destructive_fg_color" "destructive_color" "success_bg_color"
        "success_fg_color" "success_color" "warning_bg_color" "warning_fg_color" "warning_color"
        "error_bg_color" "error_fg_color" "error_color"
      ];
    in
    {
      imports = [ self.modules.nixos.theming ];
      theme.targets.gtk3 = { filter = ./gtk3.jq; file = "gtk3.css"; path = "~/.config/gtk-3.0/gtk.css"; slots = colours; };
      theme.targets.gtk4 = {
        filter = ./gtk4.jq;
        file = "gtk4.css";
        path = "~/.config/gtk-4.0/gtk.css";
        slots = colours;
      };
      # GTK theme, icons, cursor and fonts (desktop.jq), set live through dconf (and Hyprland's cursor)
      theme.targets.desktop = {
        filter = ./desktop.jq;
        file = "desktop.json";
        slots = {
          gtk_theme = "text"; icon_theme = "text"; cursor_theme = "text"; cursor_size = "number";
          font = "text"; mono_font = "text"; document_font = "text";
        };
        reload = "${desktopReload}";
      };

      environment.systemPackages = [ pkgs.adwaita-icon-theme pkgs.adw-gtk3 ];
      environment.etc."gtk-3.0/settings.ini".text = settings;
      environment.etc."gtk-4.0/settings.ini".text = settings;
      programs.dconf = {
        enable = true;
        profiles.user.databases = [ {
          settings."org/gnome/desktop/interface" = {
            gtk-theme = if dark then "adw-gtk3-dark" else "adw-gtk3";
            color-scheme = if dark then "prefer-dark" else "prefer-light";
            font-name = "Inter 11";
            document-font-name = "Source Serif 4 11";
            monospace-font-name = "JetBrains Mono 10";
            icon-theme = "Adwaita";
            cursor-theme = "macOS";
            cursor-size = lib.gvariant.mkInt32 24;
          };
        } ];
      };
    };
}
