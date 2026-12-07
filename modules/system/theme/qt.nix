{ self, ... }:
{
  # Qt apps (VLC, qimgv, LibreOffice) in the theme's colours: qt6ct picks the style and fonts, Kvantum draws
  # the widgets and carries the colours (so qt6ct's own palette stays off). NixOS's qt options set
  # QT_QPA_PLATFORMTHEME=qt5ct and QT_STYLE_OVERRIDE=kvantum and install both. The Kvantum theme "Island" is
  # a theme target (kvantum.jq): the build's in share/Kvantum, the live one in ~/.config/Kvantum/Island, which
  # Kvantum prefers (read at app start). qt6ct only copies /etc/xdg into ~/.config once and never again, so
  # its two files are links in the home folder (docs/adr/0001).
  flake.modules.nixos.qt = { config, lib, pkgs, ... }:
    let
      ini = lib.generators.toINI { };
      # the fonts: the default theme's (its tokens; Qt reads these at app start, so they follow the build's
      # default, not a live switch)
      type = config.theme.defaultTokens.type;
      ui = "${type.ui},${toString type.uiSize}"; mono = "${type.mono},${toString type.monoSize}";
      qt6ct = pkgs.writeText "qt6ct.conf" (ini {
        Appearance = { style = "kvantum"; custom_palette = false; color_scheme_path = ""; standard_dialogs = "default"; };
        Fonts = { general = "${ui},-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; fixed = "${mono},-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; };
      });
      qt5ct = pkgs.writeText "qt5ct.conf" (ini {
        Appearance = { style = "kvantum"; custom_palette = false; color_scheme_path = ""; standard_dialogs = "default"; };
        Fonts = { general = "${ui},-1,5,50,0,0,0,0,0"; fixed = "${mono},-1,5,50,0,0,0,0,0"; };
      });
      island = pkgs.runCommand "kvantum-island" { } ''
        install -D ${config.theme.default}/share/theme/default/kvantum.kvconfig $out/share/Kvantum/Island/Island.kvconfig
      '';
    in
    {
      imports = [ self.modules.nixos.theming ];
      theme.targets.kvantum = {
        filter = ./kvantum.jq;
        file = "kvantum.kvconfig";
        path = "~/.config/Kvantum/Island/Island.kvconfig";
        mode = "copy";   # unverified that Kvantum follows a link (docs/adr/0003)
        slots = [
          "window.color" "base.color" "alt.base.color" "button.color" "light.color" "mid.light.color"
          "dark.color" "mid.color" "highlight.color" "inactive.highlight.color" "text.color"
          "window.text.color" "button.text.color" "disabled.text.color" "tooltip.base.color"
          "tooltip.text.color" "highlight.text.color" "link.color" "link.visited.color"
        ];
      };
      # qt6ct for Qt 6 apps (what the session used; the hypr repo's env.lua set it until it moved here, its one
      # owner): NixOS's qt5ct choice installs both and names qt5ct
      environment.variables.QT_QPA_PLATFORMTHEME = lib.mkForce "qt6ct";
      qt = {
        enable = true;
        platformTheme = "qt5ct";
        style = "kvantum";
      };
      environment.systemPackages = [ island ];
      environment.pathsToLink = [ "/share/Kvantum" ];
      environment.etc."xdg/Kvantum/kvantum.kvconfig".text = ini { General.theme = "Island"; };
      systemd.user.tmpfiles.rules = [
        "L+ %h/.config/qt6ct/qt6ct.conf - - - - ${qt6ct}"
        "L+ %h/.config/qt5ct/qt5ct.conf - - - - ${qt5ct}"
      ];
    };
}
