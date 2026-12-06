{ inputs, self, ... }:
{
  # Neovim with the nvim repo's config carried in its wrapper (nothing in ~/.config/nvim). The programs that
  # config calls (ripgrep, nil, nixpkgs-fmt, node, gcc, tree-sitter) are listed in the repo's flake.nix.
  flake.modules.nixos.neovim = { pkgs, lib, ... }: {
    imports = [ self.modules.nixos.theming ];
    environment.systemPackages = [ (inputs.nvim.lib.mkPackage pkgs) ];
    # tokyonight recoloured by the theme (theme.jq); the nvim repo watches the file and recolours live
    theme.targets.nvim = {
      filter = ./theme.jq;
      file = "nvim.lua";
      # where the nvim repo looks; a copy, because its watcher reacts to nvim.lua itself changing
      path = "~/.local/state/theme/nvim.lua";
      mode = "copy";
      # the roles it writes, and the 16 terminal colours tokyonight takes magenta and cyan from
      slots = [ "surface" "container" "high" "highest" "primary" "onPrimary" "secondary" "onSecondary" "text" "dim"
        "outline" "good" "warn" "bad" ] ++ map (i: "ansi${toString i}") (lib.range 0 15);
    };

    # Text and code open in nvim (its .desktop runs it in a terminal).
    xdg.mime.defaultApplications = lib.genAttrs [
      "text/plain" "text/markdown" "text/x-nix" "text/x-python" "text/x-shellscript" "text/x-csrc" "text/x-c++src"
      "text/css" "text/javascript" "text/x-lua" "text/csv" "text/x-log" "text/x-readme" "text/x-makefile"
      "application/json" "application/x-shellscript" "application/toml" "application/yaml" "application/xml"
      "application/javascript" "application/x-yaml" "application/x-subrip"
    ] (_: "nvim.desktop");
  };
}