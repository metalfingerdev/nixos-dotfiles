{
  # Qt apps (VLC, qimgv, LibreOffice) in the island's teal, as gtk.nix does for GTK: qt6ct picks the style and
  # fonts, Kvantum draws the widgets and carries the colours (so qt6ct's own palette stays off). The colours are Config.qml's teal palette (config/quickshell/modules/components);
  # a different accent in the island doesn't reach Qt apps, which would need this file changed too.
  # NixOS's qt options set QT_QPA_PLATFORMTHEME=qt5ct and QT_STYLE_OVERRIDE=kvantum and install both.
  # Kvantum reads /etc/xdg live; qt6ct only copies /etc/xdg into ~/.config once and never again, so its
  # two files are links in the home folder (docs/adr/0001).
  flake.modules.nixos.qt = { lib, pkgs, ... }:
    let
      # Config.qml's teal: surface, container, high, primary, onPrimary, secondary, onSecondary
      surface = "#0e1514";
      container = "#1a2120";
      high = "#252b2a";
      primary = "#80d5c8";
      onPrimary = "#003731";
      secondary = "#334b47";
      text = "#dde4e2";
      dim = "#9aa5a2";
      ini = lib.generators.toINI { };
      qt6ct = pkgs.writeText "qt6ct.conf" (ini {
        Appearance = { style = "kvantum"; custom_palette = false; color_scheme_path = ""; standard_dialogs = "default"; };
        Fonts = { general = "Inter,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; fixed = "JetBrains Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; };
      });
      qt5ct = pkgs.writeText "qt5ct.conf" (ini {
        Appearance = { style = "kvantum"; custom_palette = false; color_scheme_path = ""; standard_dialogs = "default"; };
        Fonts = { general = "Inter,11,-1,5,50,0,0,0,0,0"; fixed = "JetBrains Mono,10,-1,5,50,0,0,0,0,0"; };
      });
      # The theme itself, as a package (Kvantum finds themes in share/Kvantum, not /etc/xdg): no SVG of its
      # own, so Kvantum draws its built-in one, tinted by these colours
      marin = pkgs.writeTextDir "share/Kvantum/Marin/Marin.kvconfig" (ini {
        General = {
          author = "marin";
          comment = "The island's teal";
          composite = true;
          translucent_windows = false;
          blurring = false;
          reduce_window_opacity = 0;
          spread_menuitems = true;
          menu_shadow_depth = 6;
        };
        GeneralColors = {
          "window.color" = surface;
          "base.color" = surface;
          "alt.base.color" = container;
          "button.color" = container;
          "light.color" = high;
          "mid.light.color" = high;
          "dark.color" = surface;
          "mid.color" = secondary;
          "highlight.color" = primary;
          "inactive.highlight.color" = secondary;
          "text.color" = text;
          "window.text.color" = text;
          "button.text.color" = text;
          "disabled.text.color" = dim;
          "tooltip.base.color" = container;
          "tooltip.text.color" = text;
          "highlight.text.color" = onPrimary;
          "link.color" = primary;
          "link.visited.color" = primary;
        };
      });
    in
    {
      qt = {
        enable = true;
        platformTheme = "qt5ct";
        style = "kvantum";
      };
      environment.systemPackages = [ marin ];
      environment.pathsToLink = [ "/share/Kvantum" ];
      environment.etc."xdg/Kvantum/kvantum.kvconfig".text = ini { General.theme = "Marin"; };
      systemd.user.tmpfiles.rules = [
        "L+ %h/.config/qt6ct/qt6ct.conf - - - - ${qt6ct}"
        "L+ %h/.config/qt5ct/qt5ct.conf - - - - ${qt5ct}"
      ];
    };
}
