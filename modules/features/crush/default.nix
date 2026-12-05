{ self, ... }:
{
  # Crush (charmbracelet): a terminal coding agent, like Claude Code, talking to the local Ollama.
  # The launcher's Coding agent action and Super+Alt+Return run `crush`; `?question` is the island's Agent.
  # Its config is /etc/crush/crush.json, which crush reads by itself (lowest priority, under ~/.config/crush).
  flake.modules.nixos.crush = { config, lib, pkgs, ... }:
    let
      llm = config.services.ollama;
      searx = config.services.searx.settings.server;
    in {
    imports = with self.modules.nixos; [ ollama searxng ];
    environment.systemPackages = [ pkgs.crush ];

    environment.etc."crush/crush.json".text = builtins.toJSON {
      providers.ollama = {
        name = "Ollama";
        base_url = "http://${llm.host}:${toString llm.port}/v1/";
        type = "openai-compat";
        # Ollama's own list and window, so the host that chooses them is the one place to change them.
        models = map (tag: {
          id = tag;
          name = tag;
          context_window = lib.toInt llm.environmentVariables.OLLAMA_CONTEXT_LENGTH;
          default_max_tokens = 2048;
        }) llm.loadModels;
      };
      # The web, through the local SearXNG (features/searxng). Every tool's description takes room in the
      # 8k window, so the lite descriptions, and only searching and reading a page.
      mcp.searxng = {
        type = "stdio";
        command = "${pkgs.mcp-searxng}/bin/mcp-searxng";
        env = { SEARXNG_URL = "http://${searx.bind_address}:${toString searx.port}"; SEARXNG_LITE_TOOLS = "true"; };
        enabled_tools = [ "searxng_web_search" "web_url_read" ];
      };
      permissions = {
        # reading never asks
        allowed_tools = [ "view" "ls" "glob" "grep" ];
        # These always ask, and -y blocks them: what changes the running system, collects garbage or
        # gets root is mine to run (AGENTS.md). It matches the command name only, so a build asks too.
        blocked_commands = [ "nixos-rebuild" "nix-collect-garbage" "sudo" "doas" "pkexec" ];
      };
      options = {
        disable_metrics = true;
        # Its default puts a "Generated with Crush" line and a trailer in commits and PRs, and GitHub lists
        # a trailer's name as a contributor.
        attribution = { trailer_style = "none"; generated_with = false; };
      };
    };
  };
}
