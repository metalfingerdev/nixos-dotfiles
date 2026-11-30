{ inputs, self, ... }:
{
  # Neovim with the nvim repo's config (read-only in ~/.config/nvim). The programs that config calls
  # (ripgrep, nil, nixpkgs-fmt, node, gcc, tree-sitter) are listed in the repo's flake.nix.
  flake.modules.nixos.neovim.home-manager.sharedModules = [ self.modules.homeManager.neovim ];

  flake.modules.homeManager.neovim = { pkgs, ... }: {
    home.file.".config/nvim".source = inputs.nvim;

    home.packages = [ (inputs.nvim.lib.mkPackage pkgs) ];
  };
}