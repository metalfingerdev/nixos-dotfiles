{ ... }:
{
  # github over 443 (ssh.github.com), some networks hang port 22; same key and git@github.com: remotes.
  # /etc/ssh/ssh_config, so no link in ~/.ssh for openssh to refuse.
  flake.modules.nixos.admin.programs.ssh.extraConfig = ''
    Host github.com
      HostName ssh.github.com
      Port 443
      User git
      IdentityFile ~/.ssh/id_ed25519_github
      IdentitiesOnly yes
  '';
}
