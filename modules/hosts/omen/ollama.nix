{ ... }:
{
  # Ollama on omen's GTX 1650 (Turing, sm_75, 4 GB of VRAM). Needs `agent`. Merged into the `omen` module.
  flake.modules.nixos.omen = { pkgs, ... }: {
    services.ollama = {
      # Built from source: there's no third-party CUDA cache, and the default compiles every GPU
      # generation, which takes hours and runs out of RAM. Another card needs its own compute capability
      # here (developer.nvidia.com/cuda-gpus: 8.6 is "sm_86").
      package = pkgs.ollama-cuda.override { cudaArches = [ "sm_75" ]; };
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
    };
  };
}
