{ inputs, self, ... }:
{
  # The five looks (docs/theming.md): Mocha (the default, voidarc's catppuccin with NixOS wallpapers), Marin
  # (the teal island look this desktop started with), and diinki's Colorshift, Aero and Retro (their GTK
  # themes, icons, fonts and wallpapers from the themes repo, CREDITS.md there). Each is a preset of the
  # quickshell repo's palettes.json plus tweaks for every target; everything they need is installed, so the
  # island or `theme set` switches between them live.
  flake.modules.nixos.looks = { lib, pkgs, ... }:
    let
      assets = inputs.themes.lib.mkPackage pkgs;
      sw = "/run/current-system/sw/share";
      catppuccin = pkgs.catppuccin-gtk.override { variant = "mocha"; accents = [ "mauve" ]; size = "standard"; };
      # diinki's terminal colours, as kitty's 16 slots
      ansi = colours: lib.listToAttrs (lib.imap0 (i: c: { name = "color${toString i}"; value = c; }) colours);
    in
    {
      imports = [ self.modules.nixos.theming ];
      theme.palette = lib.mkDefault "mocha";

      theme.themes = {
        mocha.apps = {
          desktop = {
            gtk_theme = "catppuccin-mocha-mauve-standard"; icon_theme = "Papirus-Dark";
            cursor_theme = "Bibata-Modern-Ice"; mono_font = "FiraMono Nerd Font 10";
          };
          gtk3.colours = "off";
          gtk4.colours = "off";
          kitty = { font_family = "FiraMono Nerd Font"; background_opacity = 0.5; };
          hyprland = { rounding = 12; gaps_in = 5; gaps_out = 10; };
          wallpaper.image = "${sw}/backgrounds/nixos/nixos-wallpaper-catppuccin-mocha.png";
        };

        # today's look, under its own name: every target's defaults are it
        marin.apps.wallpaper.image = "${sw}/island/assets/wallpapers/wallpaper.gif";

        colorshift.apps = {
          desktop = {
            gtk_theme = "diinki-retro-dark"; icon_theme = "Papirus-Dark"; cursor_theme = "Bibata-Modern-Ice";
            font = "Maple Mono 10"; mono_font = "Maple Mono 10";
          };
          gtk3.colours = "off";
          gtk4.colours = "off";
          kitty = ansi [ "#2b2135" "#fc4649" "#c4e881" "#ac82e9" "#7b91fc" "#f3fc7b" "#8f56e1" "#fc92fc"
                         "#92fcfa" "#fc4649" "#c4e881" "#ac82e9" "#7b91fc" "#f3fc7b" "#8f56e1" "#d8cab8" ]
            // { foreground = "#d8cab8"; background = "#141216"; cursor = "#ac82e9"; font_family = "Maple Mono";
                 background_opacity = 1; };
          hyprland = {
            rounding = 0; gaps_in = 5; gaps_out = 10; border_size = 1; active_border = "#d8cab8";
            inactive_border = "#ac82e9"; shadow_range = 16; shadow_alpha = 0.2;
          };
          island = {
            roundness = 0; liquidGlass = "off"; windowBlur = 0; islandBlur = 0; activeOpacity = 1;
            inactiveOpacity = 1; font = "Maple Mono"; mono = "Maple Mono";
          };
          wallpaper.image = "${sw}/backgrounds/themes/colorshift/colorshift.png";
        };

        aero.apps = {
          desktop = {
            gtk_theme = "diinki-aero"; icon_theme = "crystal-remix-icon-theme-diinki-version";
            cursor_theme = "Bibata-Modern-Ice";
          };
          gtk3.colours = "off";
          gtk4.colours = "off";
          kitty.background_opacity = 0.9;
          hyprland = {
            rounding = 12; gaps_in = 5; gaps_out = 10; border_size = 1; active_border = "#121212";
            inactive_border = "#121212"; shadow_range = 16; shadow_alpha = 0.35;
          };
          island = { roundness = 0.75; liquidGlass = "on"; islandBlur = 0.6; surfaceAlpha = 0.8; };
          wallpaper.image = "${sw}/backgrounds/themes/aero/aquarium.png";
        };

        retro.apps = {
          desktop = {
            gtk_theme = "ClassicPlatinumStreamlined"; icon_theme = "RetroismIcons"; cursor_theme = "macOS";
            font = "Charcoal 11"; mono_font = "Monaco 10";
          };
          gtk3.colours = "off";
          gtk4.colours = "off";
          # linux-retroism's dark terminal on the platinum desktop
          kitty = ansi [ "#9400ff" "#ff0000" "#00ff5d" "#ac82e9" "#7b91fc" "#fce40f" "#8f56e1" "#ff00ee"
                         "#92fcfa" "#ff0000" "#00ff5d" "#ac82e9" "#7b91fc" "#fce40f" "#8f56e1" "#d3d3d3" ]
            // { foreground = "#d8d8d8"; background = "#101010"; cursor = "#207874"; cursor_text_color = "#101010";
                 selection_background = "#207874"; selection_foreground = "#ffffff"; url_color = "#7b91fc";
                 tab_bar_background = "#101010"; active_tab_background = "#207874"; active_tab_foreground = "#ffffff";
                 inactive_tab_background = "#202020"; inactive_tab_foreground = "#d8d8d8";
                 active_border_color = "#207874"; inactive_border_color = "#9b9b9b";
                 font_family = "Monaco"; background_opacity = 1; };
          hyprland = {
            rounding = 0; gaps_in = 5; gaps_out = 10; border_size = 1; active_border = "#d8d8d8";
            inactive_border = "#9b9b9b"; shadow_range = 2; shadow_alpha = 0.85;
          };
          island = {
            roundness = 0; liquidGlass = "off"; windowBlur = 0; islandBlur = 0; activeOpacity = 1;
            inactiveOpacity = 1; font = "Charcoal"; mono = "Monaco";
          };
          wallpaper.image = "${sw}/backgrounds/themes/retro/metropolis.png";
        };
      };

      # every look's GTK themes, icons, cursors and wallpapers, so switching needs no rebuild
      environment.systemPackages = [
        assets catppuccin pkgs.papirus-icon-theme pkgs.bibata-cursors pkgs.nixos-artwork.wallpapers.catppuccin-mocha
      ];
      environment.pathsToLink = [ "/share/backgrounds" ];
      fonts.packages = [ assets pkgs.maple-mono.truetype pkgs.nerd-fonts.fira-mono ];
    };
}
