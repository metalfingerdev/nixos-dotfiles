{
  # The macOS cursor, for GTK (gtk.nix), X11 apps and Hyprland (hypr's env.lua names it too).
  flake.modules.nixos.cursor = { pkgs, ... }: {
    environment.systemPackages = [
      pkgs.apple-cursor
      # the "default" theme X11 apps fall back to
      (pkgs.writeTextDir "share/icons/default/index.theme" "[Icon Theme]\nInherits=macOS\n")
    ];
    environment.sessionVariables = {
      XCURSOR_THEME = "macOS";
      XCURSOR_SIZE = "24";
      HYPRCURSOR_THEME = "macOS";
      HYPRCURSOR_SIZE = "24";
    };
  };
}
