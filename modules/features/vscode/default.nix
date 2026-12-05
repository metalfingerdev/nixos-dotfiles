{
  # VS Code, the FHS build (marketplace extensions with binaries crash otherwise). Settings, keybindings and
  # extensions come from Settings Sync once you sign in, not from here (docs/adr/0001). What Nix keeps is
  # what Sync can't carry: how it starts, and the tools extensions call.
  flake.modules.nixos.vscode = { pkgs, ... }: {
    environment.systemPackages = [
      # Sign-ins (Settings Sync's own) go to GNOME Keyring, which the login unlocks (system/session):
      # VS Code doesn't recognise Hyprland and would otherwise keep them weakly encrypted and sign you out.
      (pkgs.symlinkJoin {
        inherit (pkgs.vscode-fhs) pname version;
        paths = [ pkgs.vscode-fhs ];
        meta.mainProgram = "code";
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = "wrapProgram $out/bin/code --add-flags --password-store=gnome-libsecret";
      })
      pkgs.nil              # the nix extension's language server
      pkgs.nixpkgs-fmt      # and formatter
    ];
    programs.direnv.enable = true;    # mkhl.direnv needs it on PATH
  };
}
