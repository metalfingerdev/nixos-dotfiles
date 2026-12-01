{ self, ... }:
{
  # LibreOffice, the default for Office and OpenDocument files. PDFs get Draw and Writer offered in
  # "Open with", without taking over as their default.
  flake.modules.nixos.libreoffice.home-manager.sharedModules = [ self.modules.homeManager.libreoffice ];

  flake.modules.homeManager.libreoffice = { pkgs, lib, ... }: {
    home.packages = [ pkgs.libreoffice ];
    xdg.mimeApps.defaultApplications =
      let
        writer = [ "application/msword" "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
          "application/vnd.oasis.opendocument.text" "application/rtf" ];
        calc = [ "application/vnd.ms-excel" "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
          "application/vnd.oasis.opendocument.spreadsheet" ];
        impress = [ "application/vnd.ms-powerpoint" "application/vnd.openxmlformats-officedocument.presentationml.presentation"
          "application/vnd.oasis.opendocument.presentation" ];
      in
      lib.genAttrs writer (_: "writer.desktop") // lib.genAttrs calc (_: "calc.desktop")
      // lib.genAttrs impress (_: "impress.desktop");
    xdg.mimeApps.associations.added."application/pdf" = [ "draw.desktop" "writer.desktop" ];
  };
}
