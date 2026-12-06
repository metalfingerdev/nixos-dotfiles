{ inputs, self, ... }:
{
  flake.modules.nixos.hyprland = { lib, pkgs, ... }:
    let
      # Rotates single windows (config/hypr/modules/plugins.lua). Each release is tagged for the
      # Hyprland it builds against (v0.57.0+1 is for 0.57), and a plugin only loads into that one. When
      # nixpkgs moves Hyprland on, the plugin is left out with a warning, and its binds with it, until
      # `version` and `hash` here follow (github.com/dox187/hypr-window-rotate/tags).
      version = "0.57.0+1";
      matches = lib.versions.majorMinor version == lib.versions.majorMinor pkgs.hyprland.version;
      src = pkgs.fetchFromGitHub {
        owner = "dox187";
        repo = "hypr-window-rotate";
        rev = "v${version}";
        hash = "sha256-JMZjrP8D5CQ7IE9CVh6g5BCx8GVK9C8Ff5KlE46PBmw=";
      };
      # Rotated subsurfaces (Firefox's PiP video) were clamped to the unrotated tile and cut short.
      subsurfaceFix = self.lib.optionalPatch {
        name = "hypr-window-rotate";
        patch = ./hypr-window-rotate-subsurface.patch;
        file = "${src}/src/main.cpp";
      };
      windowRotate = pkgs.hyprlandPlugins.mkHyprlandPlugin {
        pluginName = "hypr-window-rotate";
        inherit version src;
        inherit (subsurfaceFix) patches;
        buildInputs = [ pkgs.lua5_4 ];
        makeFlags = [ "PREFIX=$(out)" "VERSION=${version}" ];
        meta.description = "Rotate individual Hyprland windows in 90 degree steps";
      };

      # Liquid glass (the flake's `hyprglass` input, a release tag). Each release names the one Hyprland
      # it is written for, in .hyprland-version; for any other it is left out, and look.lua's blur stays.
      glassFor = lib.fileContents "${inputs.hyprglass}/.hyprland-version";
      glassMatches = glassFor == pkgs.hyprland.version;
      glass = pkgs.hyprlandPlugins.mkHyprlandPlugin {
        pluginName = "hyprglass";
        version = "1.2.0";
        src = inputs.hyprglass;
        nativeBuildInputs = [ pkgs.wayland-scanner ];
        buildInputs = [ pkgs.pixman pkgs.libdrm pkgs.wayland ];
        makeFlags = [ "HYPRGLASS_VERSION=1.2.0" ];
        # the Makefile has no install target
        installPhase = ''
          runHook preInstall
          install -Dm755 hyprglass.so $out/lib/hyprland/plugins/hyprglass.so
          runHook postInstall
        '';
        meta.description = "Liquid Glass blur, lens and refraction for Hyprland windows and layers";
      };
      # the plugins that match this Hyprland, in one folder hypr's plugins.lua reads (HYPR_PLUGIN_DIR)
      pluginDir = pkgs.linkFarm "hyprland-plugins" (
        lib.optional matches { name = "hypr-window-rotate.so"; path = "${windowRotate}/lib/hyprland/plugins/hypr-window-rotate.so"; }
        ++ lib.optional glassMatches { name = "hyprglass.so"; path = "${glass}/lib/hyprland/plugins/hyprglass.so"; });
    in
    {
      # awww and quickshell are user services of the graphical session (Super+R restarts them). The rest are
      # the programs the hypr config starts (its binds), so a machine with the config can't be missing one.
      imports = with self.modules.nixos; [ awww quickshell kitty yazi firefox fastfetch utils theming ];
      # the borders follow the theme (theme.jq); the hypr repo loads the file after modules/
      theme.targets.hyprland = {
        filter = ./theme.jq;
        file = "hyprland.lua";
        path = "~/.local/state/theme/hyprland.lua";   # where the hypr repo looks
        reload = "hyprctl reload";
        slots = {
          active_border = "colour"; inactive_border = "colour"; rounding = "number"; gaps_in = "number";
          gaps_out = "number"; border_size = "number"; shadow_range = "number"; shadow_power = "number";
          shadow_alpha = "number";
        };
      };
      programs.hyprland = {
        enable = true;
        xwayland.enable = true;
        withUWSM = true;
      };
      # Hyprland looks in /etc/xdg/hypr after ~/.config/hypr: the hypr repo, read-only
      environment.etc."xdg/hypr".source = inputs.hypr;
      environment.sessionVariables.HYPR_PLUGIN_DIR = "${pluginDir}";

      warnings = (if matches then subsurfaceFix.warnings else [
        "hypr-window-rotate ${version} is for Hyprland ${lib.versions.majorMinor version}, but nixpkgs has ${pkgs.hyprland.version}, so it's left out (no window rotation). Bump its version and hash in modules/features/hyprland."
      ]) ++ lib.optional (!glassMatches)
        "hyprglass is for Hyprland ${glassFor}, but nixpkgs has ${pkgs.hyprland.version}, so it's left out (no liquid glass). Move the flake's hyprglass input to the release for it (github.com/hyprnux/hyprglass/releases).";
    };
}