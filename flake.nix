{
  description = "NixOS";

  inputs = {
    nixpkgs.url     = "nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    home-manager    = { url = "github:nix-community/home-manager"; inputs.nixpkgs.follows = "nixpkgs"; };
    lanzaboote      = { url = "github:nix-community/lanzaboote"; inputs.nixpkgs.follows = "nixpkgs"; };    # secure boot
    sentinel        = { url = "github:AIZEN-Hado/Sentinel"; inputs.nixpkgs.follows = "nixpkgs"; };         # security monitor
    hyprglass       = { url = "github:hyprnux/hyprglass/v1.2.0"; flake = false; };                         # pinned, main needs unreleased Hyprland
    hypr            = { url = "github:metalfingerdev/hypr"; inputs.nixpkgs.follows = "nixpkgs"; };
    nvim            = { url = "github:metalfingerdev/nvim"; inputs.nixpkgs.follows = "nixpkgs"; };
    quickshell      = { url = "github:metalfingerdev/quickshell"; inputs.nixpkgs.follows = "nixpkgs"; };
    yazi            = { url = "github:metalfingerdev/yazi"; inputs.nixpkgs.follows = "nixpkgs"; };
    nilo-agent      = { url = "github:metalfingerdev/nilo-agent"; inputs.nixpkgs.follows = "nixpkgs"; };
    kitty           = { url = "github:metalfingerdev/kitty"; flake = false; };                            # plain files, no flake
    
    # apps not in nixpkgs
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  # every .nix file in modules/ gets loaded (docs/layout.md)
  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
