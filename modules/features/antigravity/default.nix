{
  # Google's Antigravity: the agent-first editor (a VS Code fork) and its CLI, which writes its own settings
  # (model, sign-in). Unfree, which core allows. In the `ai` bundle, with claude-code.
  flake.modules.nixos.antigravity = { pkgs, ... }: {
    environment.systemPackages = [
      # sign-ins to GNOME Keyring, as features/vscode explains
      (pkgs.symlinkJoin {
        inherit (pkgs.antigravity-ide) pname version;
        paths = [ pkgs.antigravity-ide ];
        meta.mainProgram = "antigravity-ide";
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = "wrapProgram $out/bin/antigravity-ide --add-flags --password-store=gnome-libsecret";
      })
      pkgs.antigravity-cli
    ];
  };
}
