{ self, ... }:
{
  # The local agents: models on this machine (Ollama), the web through SearXNG, Crush, the island's agent
  # and the memory file Crush and Claude Code share. Personal, so only omen lists it. Everything listens on
  # localhost only; the models, the window and the GPU build are the
  # host's to set (hosts/omen/ollama.nix); without them Ollama runs on the CPU with no model. The cloud agents are the `ai` bundle.
  flake.modules.nixos.agent.imports = with self.modules.nixos; [
    ollama
    searxng
    crush
    nilo-agent
  ];
}
