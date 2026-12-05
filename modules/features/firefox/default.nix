{
  # Firefox, as the default browser for links and HTML files.
  flake.modules.nixos.firefox = { lib, ... }: {
    programs.firefox.enable = true;
    xdg.mime.defaultApplications = lib.genAttrs [
      "x-scheme-handler/http" "x-scheme-handler/https" "x-scheme-handler/chrome"
      "text/html" "application/xhtml+xml"
      "application/x-extension-htm" "application/x-extension-html" "application/x-extension-shtml"
      "application/x-extension-xhtml" "application/x-extension-xht"
    ] (_: "firefox.desktop");
  };
}
