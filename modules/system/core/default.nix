{ self, ... }:
{
  # What every machine needs, desktop or not. A machine's people come from modules/users/, its hardware
  # from its host.
  flake.modules.nixos.core = { lib, pkgs, ... }: {
    imports = with self.modules.nixos; [
      bootloader
      nix
      home-manager
      nix-ld
      etc-nixos
    ];

    # Where this repo is checked out, for the rebuild commands, the agents and the island. Nix only sees a
    # store copy of the flake, so it's a convention: a person who cloned elsewhere sets it in their module.
    environment.sessionVariables.NIXOS_FLAKE = lib.mkDefault "\${HOME}/nixos-dotfiles";

    environment.systemPackages = with pkgs; [
      vim                 # not vim-full: that's GUI vim and every language binding (553 MiB), next to neovim
      wget
      git
    ];
  };
}
