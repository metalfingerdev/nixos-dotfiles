{ inputs, self, ... }:
{
  # Installs what every theme of the themes repo needs (its `packages` and `fonts`, as nixpkgs attribute
  # paths, or { attr, args } for an override), plus the repo's own GTK themes, icons, fonts and pictures, so
  # switching needs no rebuild. The themes themselves are the repo's theme.json files (docs/theming.md).
  flake.modules.nixos.looks = { lib, pkgs, ... }:
    let
      themes = inputs.themes.lib.themes;
      pkg = p: if lib.isString p then lib.getAttrFromPath (lib.splitString "." p) pkgs
        else (lib.getAttrFromPath (lib.splitString "." p.attr) pkgs).override p.args;
      needs = key: lib.unique (lib.concatMap (t: map pkg (t.${key} or [ ])) (lib.attrValues themes));
      sw = "/run/current-system/sw/share";
      # the folders with the themes' pictures, for the island's picker (Wallpaper.qml)
      own = lib.filter (n: lib.attrNames (builtins.readDir "${inputs.themes}/themes/${n}") != [ "theme.json" ]) (lib.attrNames themes);
      wallpapers = lib.concatMapStringsSep ":" (d: "${sw}/backgrounds/${d}") ([ "nixos" ] ++ map (n: "themes/${n}") own);
      assets = inputs.themes.lib.mkPackage pkgs;
    in
    {
      imports = [ self.modules.nixos.theming ];
      theme.palette = lib.mkDefault "mocha";

      environment.systemPackages = [ assets ] ++ needs "packages";
      fonts.packages = [ assets ] ++ needs "fonts";
      environment.sessionVariables.ISLAND_WALLPAPERS = wallpapers;
      systemd.user.services.quickshell.environment.ISLAND_WALLPAPERS = wallpapers;
      environment.pathsToLink = [ "/share/backgrounds" ];
    };
}
