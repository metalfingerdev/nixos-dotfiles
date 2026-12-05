{
  # Small tools the desktop calls (brightnessctl and playerctl for hypr's brightness and media keys,
  # grimblast for screenshots, libnotify's notify-send) and everyday command-line ones.
  flake.modules.nixos.utils = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      brightnessctl
      playerctl
      libnotify
      grimblast
      usbutils
      thunar
      p7zip
      xclip
      btop
      bluetuith
      wiremix
      file
      jq
      gifsicle
      yt-dlp
      ffmpeg
    ];
  };
}
