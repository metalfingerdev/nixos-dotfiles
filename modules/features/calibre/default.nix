{
  # Converts EPUB to AZW3 and sends books to a Kindle.
  flake.modules.nixos.calibre = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.calibre ];
    xdg.mime.defaultApplications."application/epub+zip" = "calibre-ebook-viewer.desktop";
  };
}
