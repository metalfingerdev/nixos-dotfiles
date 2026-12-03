{ ... }:
{
  # Ollama on omen's GTX 1650 (Turing, sm_75, 4 GB of VRAM). Needs `agent`. Merged into the `omen` module.
  flake.modules.nixos.omen = { pkgs, ... }: {
    # cache.nixos.org carries no CUDA (unfree): the NixOS CUDA team's cache does (wiki.nixos.org/wiki/CUDA).
    # A rebuild only uses caches the running system already knows, so give it this one on the first build
    # (a new NVIDIA host copies this file and does the same, see docs/new-machine.md):
    #   nixos-rebuild build --flake .#omen \
    #     --option extra-substituters https://cache.nixos-cuda.org \
    #     --option extra-trusted-public-keys cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=
    nix.settings = {
      substituters = [ "https://cache.nixos-cuda.org" ];
      trusted-public-keys = [ "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=" ];
    };

    services.ollama = {
      # As nixpkgs builds it, so it comes from the cache above. An sm_75-only build would run the same
      # and take ~360 MiB less, but no cache has it: it compiles here and needs tens of GB of scratch space.
      package = pkgs.ollama-cuda;
      # Pulled on the first start, then kept. Stay at ~3B parameters or smaller: a bigger model spills
      # into RAM and crawls.
      loadModels = [
        "qwen3.5:2b"         # chat, ~3.5 GB loaded
      ];
      # The list is the whole truth: a model dropped from it (or pulled by hand) is deleted.
      syncModels = true;
      # Ollama's default is 4k below 24 GB of VRAM, and an agent's prompt (tools, files) fills that at once.
      # 8k fits 4 GB of VRAM with a 2B model; a bigger window needs more.
      environmentVariables.OLLAMA_CONTEXT_LENGTH = "8192";
      # Free VRAM llama.cpp keeps back when placing layers (MiB). The vision projector's ~890 MiB worst case
      # is added on top, so Ollama's default (~800) came up 100 MiB short and left 2 of 25 layers on the CPU.
      environmentVariables.LLAMA_ARG_FIT_TARGET = "512";
    };
  };
}
