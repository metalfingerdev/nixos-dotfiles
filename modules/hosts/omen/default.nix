{ inputs, self, ... }:
{
  # omen, my HP Omen laptop: a Radeon iGPU runs the desktop, a GTX 1650 is offloaded to (omen.nix).
  # Its own module is split over omen.nix and the files beside it, which merge into `omen`: only this machine needs them.
  flake.nixosConfigurations.omen = inputs.nixpkgs.lib.nixosSystem {
    modules = with self.modules.nixos; [
      omen
      admin               # me: account and git identity
      secure-boot
      radeon-vega-cezanne        # the iGPU that runs the desktop
      geforce-gtx-1650-mobile    # the dGPU, off until `nvidia-offload`
      amd2nvidia-gpu-offload     # the iGPU displays, the dGPU renders only when asked
      zram
      sentinel            # security monitor: new programs and connections, alerts in journalctl -u sentinel
      greeter             # the island's own login screen instead of ly; remove this line to go back
      desktop
      terminal
      development
      apps
      media               # Stremio and qBittorrent
      editing
      agent               # the local LLM stack: Ollama, SearXNG, Crush, the island's agent
      ai                  # Claude Code and Antigravity
    ];
  };
}
