{ inputs, ... }:
{
  # kitty, the terminal that hypr's binds and the island open, wrapped with the kitty repo's config (a
  # flake input): it runs with --config, so nothing is read from ~/.config/kitty.
  flake.modules.nixos.kitty = { pkgs, ... }: {
    environment.systemPackages = [
      (inputs.wrappers.wrappers.kitty.wrap {
        inherit pkgs;
        extraConfig = "include ${inputs.kitty}/kitty.conf";
      })
    ];
  };
}
