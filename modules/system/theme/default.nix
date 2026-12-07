{ self, ... }:
{
  # The theme engine every themed app plugs into (theming.nix), the looks it installs (looks.nix), and the
  # build's own defaults for the cursor, GTK, Qt and fonts, taken from the default theme. The rules are in
  # docs/theming-contract.md; the themes themselves, with their pictures, in the themes repo.
  flake.modules.nixos.theme.imports = with self.modules.nixos; [
    theming
    looks
    cursor
    gtk
    qt
    fonts
  ];
}
