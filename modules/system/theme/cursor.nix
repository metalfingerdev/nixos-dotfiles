{ self, ... }:
{
  # The cursor for X11 apps and Hyprland at start (hypr's env.lua names it too): the default theme's
  # (gtk.nix's desktop look); a switch sets it live through the desktop target. Every look's cursor
  # theme is installed (looks.nix); macOS is the one a theme without its own gets.
  flake.modules.nixos.cursor = { config, pkgs, ... }:
    let
      cursor = config.theme.defaultApps.desktop.cursor_theme or "macOS";
      size = toString (config.theme.defaultApps.desktop.cursor_size or 24);
    in
    {
      imports = [ self.modules.nixos.theming ];
      environment.systemPackages = [
        pkgs.apple-cursor
        # the "default" theme X11 apps fall back to
        (pkgs.writeTextDir "share/icons/default/index.theme" "[Icon Theme]\nInherits=${cursor}\n")
      ];
      environment.sessionVariables = {
        XCURSOR_THEME = cursor;
        XCURSOR_SIZE = size;
        HYPRCURSOR_THEME = cursor;
        HYPRCURSOR_SIZE = size;
      };
    };
}
