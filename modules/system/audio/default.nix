{
  # Sound: PipeWire, also serving PulseAudio and ALSA apps (32-bit ones too, for Steam), with rtkit so
  # it can run at realtime priority and doesn't crackle under load. pavucontrol and pulsemixer adjust it.
  flake.modules.nixos.audio = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [ pavucontrol pulsemixer ];
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };
  };
}
