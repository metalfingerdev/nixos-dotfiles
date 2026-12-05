{
  # VLC, as the default player for video and audio.
  flake.modules.nixos.vlc = { pkgs, lib, ... }: {
    environment.systemPackages = [ pkgs.vlc ];
    xdg.mime.defaultApplications = lib.genAttrs [
      "video/mp4" "video/matroska" "video/webm" "video/quicktime" "video/x-msvideo" "video/mpeg"
      "video/x-flv" "video/ogg"
      "audio/mpeg" "audio/flac" "audio/ogg" "audio/opus" "audio/mp4" "audio/aac" "audio/x-wav"
      "audio/x-flac" "audio/webm" "audio/x-matroska"
    ] (_: "vlc.desktop");
  };
}
