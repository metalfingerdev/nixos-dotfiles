{ self, ... }:
{
  # git config shared by everyone, and gh. git itself comes from core; who you are (name, email, and
  # my GitHub-over-SSH rewrite) is in your own module in modules/users/.
  flake.modules.nixos.git.home-manager.sharedModules = [ self.modules.homeManager.git ];

  flake.modules.homeManager.git = { config, pkgs, lib, ... }: {
    programs.git.enable = true;
    programs.git.package = null; # core installs git; this only writes the config
    home.packages = [ pkgs.gh ];
    # HTTPS remotes log in with gh's token (`gh auth login` once), as `gh auth setup-git` would set up:
    # SSH and HTTPS both work, whichever a remote uses.
    programs.git.settings.credential = {
      "https://github.com".helper = [ "" "!${pkgs.gh}/bin/gh auth git-credential" ];
      "https://gist.github.com".helper = [ "" "!${pkgs.gh}/bin/gh auth git-credential" ];
    };

    # Nix does not read gh's login, so bridge it: on each activation copy the gh token into the
    # user's nix.conf (mode 600, outside the store and the repo) so flake updates of GitHub inputs
    # are not rate-limited. Skipped when gh is not logged in.
    home.activation.nixGithubToken = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if ${pkgs.gh}/bin/gh auth status >/dev/null 2>&1; then
        mkdir -p "${config.xdg.configHome}/nix"
        (umask 077; echo "access-tokens = github.com=$(${pkgs.gh}/bin/gh auth token)" > "${config.xdg.configHome}/nix/nix.conf")
      fi
    '';
  };
}
