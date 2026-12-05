{
  # Python 3 with pandas and numpy. Projects with their own dependencies use uv (features/shell).
  flake.modules.nixos.python3 = { pkgs, ... }: {
    environment.systemPackages = [
      (pkgs.python3.withPackages (ps: with ps; [
        pandas
        numpy
      ]))
    ];
  };
}
