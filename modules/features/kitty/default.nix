{ inputs, self, ... }:
{
  # kitty, the terminal that hypr's binds and the island open, wrapped with the kitty repo's config (a
  # flake input): it runs with --config, so nothing is read from ~/.config/kitty. Its colours come from the
  # theme (theme.jq): the build's default, then the live pick if there is one (a missing include is only a
  # note on stderr), reloaded in every open window by SIGUSR1.
  flake.modules.nixos.kitty = { config, lib, pkgs, ... }: {
    imports = [ self.modules.nixos.theming ];
    theme.targets.kitty = {
      filter = ./theme.jq;
      file = "kitty.conf";
      reload = "pkill -USR1 -x '\\.kitty-wrapped|kitty'";
      slots = lib.genAttrs ([
        "foreground" "background" "selection_foreground" "selection_background" "cursor" "cursor_text_color"
        "url_color" "active_border_color" "inactive_border_color" "bell_border_color" "tab_bar_background"
        "active_tab_foreground" "active_tab_background" "inactive_tab_foreground" "inactive_tab_background"
      ] ++ map (i: "color${toString i}") (lib.range 0 15)) (_: "colour")
        // { font_family = "text"; font_size = "number"; background_opacity = "number"; };
    };
    environment.systemPackages = [
      (inputs.wrappers.wrappers.kitty.wrap {
        inherit pkgs;
        extraConfig = ''
          include ${inputs.kitty}/kitty.conf
          include ${config.theme.default}/share/theme/default/kitty.conf
          include ${config.theme.targets.kitty.path}
        '';
      })
    ];
  };
}
