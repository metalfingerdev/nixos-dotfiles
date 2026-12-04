{ ... }:
{
  # my ~/.ssh/config: github with my key
  flake.modules.nixos.admin.home-manager.users.admin = { lib, ... }: {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      # github over 443 (ssh.github.com), some networks hang port 22; same key and git@github.com: remotes
      settings."github.com" = {
        HostName = "ssh.github.com";
        Port = 443;
        User = "git";
        IdentityFile = "~/.ssh/id_ed25519_github";
        IdentitiesOnly = true;
      };
    };
    # hm links ~/.ssh/config into the store -> openssh "Bad owner or permissions", so swap in a 600 copy
    home.activation.deSymlinkSshConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ -L "$HOME/.ssh/config" ]; then
        run install -m600 "$(readlink -f "$HOME/.ssh/config")" "$HOME/.ssh/config.tmp"
        run mv "$HOME/.ssh/config.tmp" "$HOME/.ssh/config"
      fi
    '';
    # else the next change moves the copy to config.backup and the one after fails on it
    home.activation.dropSshConfigCopy = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
      [ -L "$HOME/.ssh/config" ] || run rm -f "$HOME/.ssh/config"
    '';
  };
}
