{ self, ... }:
{
  # Audio, video, image and document editors: large, so a host picks this bundle only if it wants them.
  flake.modules.nixos.editing.imports = with self.modules.nixos; [
    audacity
    kdenlive
    handbrake
    gimp
    libreoffice
    calibre
  ];
}
