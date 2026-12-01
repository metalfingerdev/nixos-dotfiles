{ inputs, self, ... }:
{
  # Neovim with the nvim repo's config (read-only in ~/.config/nvim). The programs that config calls
  # (ripgrep, nil, nixpkgs-fmt, node, gcc, tree-sitter) are listed in the repo's flake.nix.
  flake.modules.nixos.neovim.home-manager.sharedModules = [ self.modules.homeManager.neovim ];

  flake.modules.homeManager.neovim = { pkgs, lib, ... }: {
    home.file.".config/nvim".source = inputs.nvim;

    home.packages = [ (inputs.nvim.lib.mkPackage pkgs) ];

    # Text and code open in nvim (its .desktop runs it in a terminal).
    xdg.mimeApps.defaultApplications = lib.genAttrs [
      "text/plain" "text/markdown" "text/x-nix" "text/x-python" "text/x-shellscript" "text/x-csrc" "text/x-c++src"
      "text/css" "text/javascript" "text/x-lua" "text/csv" "text/x-log" "text/x-readme" "text/x-makefile"
      "application/json" "application/x-shellscript" "application/toml" "application/yaml" "application/xml"
      "application/javascript" "application/x-yaml" "application/x-subrip"
    ] (_: "nvim.desktop");
  };
}