{ inputs, self, ... }:
{
  # yazi, the terminal file manager, with the yazi repo's config (read-only in ~/.config/yazi). Zip
  # and other archives open in it, and so do directories.
  flake.modules.nixos.yazi.home-manager.sharedModules = [ self.modules.homeManager.yazi ];

  flake.modules.homeManager.yazi = { pkgs, lib, ... }: {
    home.file.".config/yazi".source = inputs.yazi;
    home.packages = [ (inputs.yazi.lib.mkPackage pkgs) ];
    xdg.mimeApps.defaultApplications = lib.genAttrs [
      "inode/directory" "application/zip" "application/x-tar" "application/gzip" "application/x-7z-compressed"
      "application/vnd.rar" "application/x-rar" "application/x-xz" "application/x-bzip2"
      "application/x-compressed-tar" "application/x-xz-compressed-tar" "application/x-bzip2-compressed-tar"
      "application/zstd" "application/x-zstd-compressed-tar"
    ] (_: "yazi.desktop");
  };
}