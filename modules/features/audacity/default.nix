{
  # Audacity, to record and edit audio.
  flake.modules.nixos.audacity = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.audacity ];
  };
}
