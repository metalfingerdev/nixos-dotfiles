{
  # Adwaita icons for GTK apps (Thunar, Blueman, pavucontrol), the fonts of fonts.nix and the cursor of
  # cursor.nix, named where GTK keeps its own settings instead of asking fontconfig: /etc/gtk-*/settings.ini,
  # and the system dconf database, which GTK 4 and libadwaita read through the settings portal.
  flake.modules.nixos.gtk = { lib, pkgs, ... }:
    let
      settings = lib.generators.toINI { } {
        Settings = {
          gtk-cursor-theme-name = "macOS";
          gtk-cursor-theme-size = 24;
          gtk-font-name = "Inter 11";
          gtk-icon-theme-name = "Adwaita";
        };
      };
    in
    {
      environment.systemPackages = [ pkgs.adwaita-icon-theme ];
      environment.etc."gtk-3.0/settings.ini".text = settings;
      environment.etc."gtk-4.0/settings.ini".text = settings;
      programs.dconf = {
        enable = true;
        profiles.user.databases = [ {
          settings."org/gnome/desktop/interface" = {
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
