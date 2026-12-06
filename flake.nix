{
  description = "NixOS";

  inputs = {
    nixpkgs.url     = "nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    lanzaboote      = { url = "github:nix-community/lanzaboote"; inputs.nixpkgs.follows = "nixpkgs"; };    # secure boot
    sentinel        = { url = "github:AIZEN-Hado/Sentinel"; inputs.nixpkgs.follows = "nixpkgs"; };         # security monitor
    hyprglass       = { url = "github:hyprnux/hyprglass/v1.2.0"; flake = false; };                         # pinned, main needs unreleased Hyprland
    hypr            = { url = "github:metalfingerdev/hypr"; inputs.nixpkgs.follows = "nixpkgs"; };
    nvim            = { url = "github:metalfingerdev/nvim"; inputs.nixpkgs.follows = "nixpkgs"; };
    quickshell      = { url = "github:metalfingerdev/quickshell"; inputs.nixpkgs.follows = "nixpkgs"; };
    yazi            = { url = "github:metalfingerdev/yazi"; inputs.nixpkgs.follows = "nixpkgs"; };
    nilo-agent      = { url = "github:metalfingerdev/nilo-agent"; inputs.nixpkgs.follows = "nixpkgs"; };
    kitty           = { url = "github:metalfingerdev/kitty"; flake = false; };                            # plain files, no flake
    themes          = { url = "github:metalfingerdev/themes"; inputs.nixpkgs.follows = "nixpkgs"; };          # the looks' GTK themes, icons, fonts, wallpapers
    wrappers        = { url = "github:BirdeeHub/nix-wrapper-modules"; inputs.nixpkgs.follows = "nixpkgs"; }; # apps wrapped with their config
  };

  # every .nix file in modules/ gets loaded (docs/layout.md)
  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
