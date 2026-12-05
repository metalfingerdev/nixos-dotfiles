{
  # qimgv, the default viewer for every common image format.
  flake.modules.nixos.qimgv = { pkgs, lib, ... }: {
    environment.systemPackages = [ pkgs.qimgv ];
    xdg.mime.defaultApplications = lib.genAttrs
      (map (t: "image/" + t) [ "jpeg" "png" "gif" "webp" "bmp" "tiff" "avif" "heic" "jxl" "svg+xml" "x-icon" ])
      (_: "qimgv.desktop");
  };
}
