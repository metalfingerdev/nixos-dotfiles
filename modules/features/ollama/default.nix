{ lib, ... }:
{
  # Local LLMs. Ollama listens on 127.0.0.1:11434 only. It is only the service: a host chooses its
  # models, its context window and the GPU build to fit its hardware (omen: hosts/omen/ollama.nix).
  flake.modules.nixos.ollama = {
    services.ollama.enable = true;
    # Ollama's own default, stated because the island's agent reads the number (and Crush too).
    services.ollama.environmentVariables.OLLAMA_CONTEXT_LENGTH = lib.mkDefault "4096";
  };
}
