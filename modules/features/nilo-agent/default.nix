{ self, inputs, ... }:
{
  # The island's Agent (config/quickshell, services/Agent.qml) runs `nilo-agent` and talks JSON lines to it.
  # The program is the nilo-agent input (a fork of Nihil-Shell's Nilo, MIT). All three of its levels are
  # offered; the island asks before every change, command and desktop action, and its setting (Chat by
  # default) lives in ~/.local/state/quickshell/agent.json. Its own tools come on PATH with its package;
  # the system's (hyprctl, systemctl, journalctl) are named here.
  flake.modules.nixos.nilo-agent = { config, pkgs, lib, ... }:
    let
      llm = config.services.ollama;
      searx = config.services.searx.settings.server;
      settings = pkgs.writeText "nilo.json" (builtins.toJSON {
        ollama = "http://${llm.host}:${toString llm.port}";
        language = "en";
        # Ollama's own list and window: features/ollama stays the one place to change them
        models = map (tag: { inherit tag; label = tag; }) llm.loadModels;
        contextLength = lib.toInt llm.environmentVariables.OLLAMA_CONTEXT_LENGTH;
        searxng = "http://${searx.bind_address}:${toString searx.port}";
        hyprctl = "${config.programs.hyprland.package}/bin/hyprctl";
        terminal = "kitty";
        # No Co-authored-by trailer on its commits: they stay mine
        coauthor = null;
        context = "${inputs.nilo-agent}/nilo.md";
        systemctl = "${config.systemd.package}/bin/systemctl";
        journalctl = "${config.systemd.package}/bin/journalctl";
        ollamaUnit = "ollama.service";
        host = config.networking.hostName;
        flake = self.lib.flakePath config;
      });
    in
    {
      imports = with self.modules.nixos; [ ollama searxng ];
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "nilo-agent" ''
          exec ${inputs.nilo-agent.lib.mkPackage pkgs}/bin/nilo-agent --config ${settings} \
            --state "''${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/agent.json" "$@"
        '')
      ];
    };
}
