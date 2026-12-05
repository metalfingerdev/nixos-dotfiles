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
      scheme = "${pkgs.jq}/bin/jq -r 'if .dark then \"prefer-dark\" else \"prefer-light\" end' \"\${XDG_STATE_HOME:-$HOME/.local/state}/theme/palette.json\"";
    in
    {
      imports = [ self.modules.nixos.theming ];
      theme.targets.gtk3 = { filter = ./gtk3.jq; file = "gtk3.css"; path = "~/.config/gtk-3.0/gtk.css"; seed = true; };
      theme.targets.gtk4 = {
        filter = ./gtk4.jq;
        file = "gtk4.css";
        path = "~/.config/gtk-4.0/gtk.css";
        seed = true;
        reload = "${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/color-scheme \"'$(${scheme})'\"";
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
