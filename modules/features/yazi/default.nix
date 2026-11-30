{ inputs, self, ... }:
{
  # yazi, the terminal file manager, with the yazi repo's config (read-only in ~/.config/yazi). Zip
  # files open in it.
  flake.modules.nixos.yazi.home-manager.sharedModules = [ self.modules.homeManager.yazi ];

  flake.modules.homeManager.yazi = { pkgs, ... }: {
    home.file.".config/yazi".source = inputs.yazi;
    home.packages = [ (inputs.yazi.lib.mkPackage pkgs) ];
    xdg.mimeApps.defaultApplications."application/zip" = "yazi.desktop";
  };
}