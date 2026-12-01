{ self, ... }:
{
  # VLC, as the default player for video and audio.
  flake.modules.nixos.vlc.home-manager.sharedModules = [ self.modules.homeManager.vlc ];

  flake.modules.homeManager.vlc = { pkgs, lib, ... }: {
    home.packages = [ pkgs.vlc ];
    xdg.mimeApps.defaultApplications = lib.genAttrs [
      "video/mp4" "video/matroska" "video/webm" "video/quicktime" "video/x-msvideo" "video/mpeg"
      "video/x-flv" "video/ogg"
      "audio/mpeg" "audio/flac" "audio/ogg" "audio/opus" "audio/mp4" "audio/aac" "audio/x-wav"
      "audio/x-flac" "audio/webm" "audio/x-matroska"
    ] (_: "vlc.desktop");
  };
}
