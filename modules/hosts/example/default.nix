{ inputs, self, ... }:
{
  # A template: the desktop, terminal, development tools and apps. No secure-boot (set it up later,
  # docs/secure-boot.md), no `agent` or `ai` bundle (personal, opt-in), no swap file.
  # A GPU driver is one module per card in modules/drivers (omen's two are examples): copy the nearest one,
  # name it after your card and list it below. A laptop with two GPUs also needs `amd2nvidia-gpu-offload` and the bus IDs
  # in example.nix (see modules/hosts/omen/omen.nix, ids from `lspci`).
  flake.nixosConfigurations.example = inputs.nixpkgs.lib.nixosSystem {
    modules = with self.modules.nixos; [
      example
      changeme            # CHANGE: your user module (modules/users/<you>)
      desktop
      terminal
      development
      apps
      # your-gpu           # modules/drivers/<your card>
    ];
  };
}
