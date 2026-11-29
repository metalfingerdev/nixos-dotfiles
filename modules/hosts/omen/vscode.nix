{ ... }:
{
  # omen's VS Code, on top of the shared feature (features/vscode): the Python and web extensions, the
  # Claude one, and my settings. Its Radeon wrapper is in radeon.nix. Merged into the `omen` module;
  # needs `development`.
  flake.modules.nixos.omen.home-manager.sharedModules = [ ({ config, pkgs, ... }: {
    programs.vscode.profiles.default.extensions = (with pkgs.vscode-extensions; [
      ms-python.python
      ms-python.vscode-pylance
      ms-python.debugpy
      ms-python.vscode-python-envs
      svelte.svelte-vscode
      dbaeumer.vscode-eslint
      esbenp.prettier-vscode
      bradlc.vscode-tailwindcss
      yoavbls.pretty-ts-errors
      anthropic.claude-code
    ]) ++ pkgs.vscode-utils.extensionsFromVscodeMarketplace [
      # Not packaged in nixpkgs
      {
        publisher = "oven";
        name = "bun-vscode";
        version = "0.0.32";
        hash = "sha256-VlruOHiF5/wVhVVW1rq6DEc90u3IwbxD/tpTXyphD+U=";
      }
    ];
    # My settings, linked live to the config/vscode checkout so VS Code's own edits land there (and the
    # shared defaults are never seeded over it).
    xdg.configFile."Code/User/settings.json".source = config.lib.file.mkOutOfStoreSymlink
      "${config.home.sessionVariables.NIXOS_FLAKE}/config/vscode/settings.json";
  }) ];
}
