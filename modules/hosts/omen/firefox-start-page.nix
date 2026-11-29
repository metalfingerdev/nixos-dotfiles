{ ... }:
{
  # omen's Firefox start page: the wallpaper, full screen. Merged into the `omen` module; needs `firefox`.
  flake.modules.nixos.omen = { pkgs, ... }:
    let
      # The store folder repeats the repo's layout, so the page's relative link to the picture works there
      # and when start-page.html is opened from the repo (assets/README.md says where the picture comes from).
      # Copies, not links: Firefox won't load a file: picture that is a symlink to somewhere else, and
      # linkFarm makes exactly those.
      startPage = pkgs.runCommand "firefox-start-page" { } ''
        install -D ${./start-page.html} $out/modules/hosts/omen/start-page.html
        install -D ${../../../assets/firefox/marin.gif} $out/assets/firefox/marin.gif
      '';
    in
    {
      # A fixed path (a store path changes with every edit, and an old one disappears with the next
      # garbage collection), so a home page Firefox has saved keeps working across rebuilds.
      environment.etc."firefox-start-page".source = startPage;

      # A policy, not a profile: it reaches every profile and never replaces the ones people have.
      # It covers the home page and a new window, not Ctrl+T (Firefox has no policy for that).
      programs.firefox.policies.Homepage = {
        URL = "file:///etc/firefox-start-page/modules/hosts/omen/start-page.html";
        StartPage = "homepage";
      };
    };
}
