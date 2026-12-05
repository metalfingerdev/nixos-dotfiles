{
  # GIMP, to edit images.
  flake.modules.nixos.gimp = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.gimp ];
  };
}
