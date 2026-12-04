{ ... }:
{
  # my firefox start page: the wallpaper, full screen
  flake.modules.nixos.admin = { pkgs, ... }:
    let
      # same layout as the repo so the page's relative link to the gif works
      # copies not links, firefox won't load a file: picture that's a symlink
      startPage = pkgs.runCommand "firefox-start-page" { } ''
        install -D ${./start-page.html} $out/modules/users/admin/start-page.html
        install -D ${../../../assets/firefox/marin.gif} $out/assets/firefox/marin.gif
      '';
    in
    {
      # fixed path, a store path changes every edit and gets garbage collected
      environment.etc."firefox-start-page".source = startPage;
      # policy not profile: reaches every profile, home page + new window (no policy for ctrl+t)
      programs.firefox.policies.Homepage = {
        URL = "file:///etc/firefox-start-page/modules/users/admin/start-page.html";
        StartPage = "homepage";
      };
    };
}
