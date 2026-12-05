{ inputs, ... }:
{
  # yazi, the terminal file manager, with the yazi repo's config carried in its wrapper (YAZI_CONFIG_HOME,
  # nothing in ~/.config/yazi). Zip and other archives open in it, and so do directories.
  flake.modules.nixos.yazi = { pkgs, lib, ... }: {
    environment.systemPackages = [ (inputs.yazi.lib.mkPackage pkgs) ];
    xdg.mime.defaultApplications = lib.genAttrs [
      "inode/directory" "application/zip" "application/x-tar" "application/gzip" "application/x-7z-compressed"
      "application/vnd.rar" "application/x-rar" "application/x-xz" "application/x-bzip2"
      "application/x-compressed-tar" "application/x-xz-compressed-tar" "application/x-bzip2-compressed-tar"
      "application/zstd" "application/x-zstd-compressed-tar"
    ] (_: "yazi.desktop");
  };
}