{
  # git config shared by everyone (/etc/gitconfig), and gh. git itself comes from core; who you are (name,
  # email) is in your own module in modules/users/.
  flake.modules.nixos.git = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.gh ];
    programs.git = {
      enable = true;
      # HTTPS remotes log in with gh's token (`gh auth login` once), as `gh auth setup-git` would set up:
      # SSH and HTTPS both work, whichever a remote uses.
      config.credential = {
        "https://github.com".helper = [ "" "!${pkgs.gh}/bin/gh auth git-credential" ];
        "https://gist.github.com".helper = [ "" "!${pkgs.gh}/bin/gh auth git-credential" ];
      };
    };
  };
}
