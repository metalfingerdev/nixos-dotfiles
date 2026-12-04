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

    # gh token -> user nix.conf so flake updates aren't rate-limited (600, outside the store)
    # only swaps the access-tokens line, the rest of the file stays; skipped if gh isn't logged in or it's a link
    home.activation.nixGithubToken = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      conf="${config.xdg.configHome}/nix/nix.conf"
      if ${pkgs.gh}/bin/gh auth status >/dev/null 2>&1 && [ ! -L "$conf" ]; then
        mkdir -p "$(dirname "$conf")"
        (umask 077
         { grep -v '^access-tokens' "$conf" 2>/dev/null || true
           echo "access-tokens = github.com=$(${pkgs.gh}/bin/gh auth token)"; } > "$conf.tmp"
         mv "$conf.tmp" "$conf")
      fi
    '';
  };
}
