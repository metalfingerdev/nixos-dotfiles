{
  # Claude Code. It writes its own ~/.claude (settings, memory, my CLAUDE.md); nothing of it is declared here.
  flake.modules.nixos.claude-code = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.claude-code ];
    # the .desktop is Claude Code's own, written into ~/.local/share/applications by it
    xdg.mime.defaultApplications."x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
  };
}
