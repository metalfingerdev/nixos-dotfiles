{
  # HandBrake, to convert video.
  flake.modules.nixos.handbrake = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.handbrake ];
  };
}
