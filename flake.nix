{
  description = "NixOS";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Zen, the browser (Gecko: Firefox with vertical tabs and a compact mode of its own), with its
    # Home Manager module: modules/features/zen. nixpkgs doesn't package it.
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Liquid glass on windows and the island (modules/features/hyprland). Pinned to a release tag: each
    # is written for one Hyprland, and `main` needs Hyprland's unreleased master, which nixpkgs doesn't have.
    hyprglass = { url = "github:hyprnux/hyprglass/v1.2.0"; flake = false; };

    # Dotfiles, each its own repo (checked out in config/, ignored here). Their files are linked into
    # ~/.config as they are. Those with a flake.nix also say which programs their config calls
    # (`lib.mkPackage pkgs`), so this repo doesn't keep that list: they follow our nixpkgs, one of each.
    hypr = { url = "github:metalfingerdev/hypr"; inputs.nixpkgs.follows = "nixpkgs"; };
    nvim = { url = "github:metalfingerdev/nvim"; inputs.nixpkgs.follows = "nixpkgs"; };
    quickshell = { url = "github:metalfingerdev/quickshell"; inputs.nixpkgs.follows = "nixpkgs"; };
    yazi = { url = "github:metalfingerdev/yazi"; inputs.nixpkgs.follows = "nixpkgs"; };
    # The island agent's program and context (modules/features/nilo-agent runs it).
    nilo-agent = { url = "github:metalfingerdev/nilo-agent"; inputs.nixpkgs.follows = "nixpkgs"; };
    # Sentinel, my security monitor: its package and NixOS service (modules/system/sentinel).
    sentinel = { url = "github:AIZEN-Hado/Sentinel"; inputs.nixpkgs.follows = "nixpkgs"; };
    # No programs to list: kitty's config calls none.
    kitty = { url = "github:metalfingerdev/kitty"; flake = false; };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; }
      (inputs.import-tree ./modules);
}