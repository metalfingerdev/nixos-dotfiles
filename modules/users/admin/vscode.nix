{ ... }:
{
  # my extensions and settings, on top of features/vscode; nothing happens without it
  flake.modules.nixos.admin.home-manager.users.admin = { config, lib, pkgs, ... }:
    lib.mkIf config.programs.vscode.enable {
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
        # not in nixpkgs
        {
          publisher = "oven";
          name = "bun-vscode";
          version = "0.0.32";
          hash = "sha256-VlruOHiF5/wVhVVW1rq6DEc90u3IwbxD/tpTXyphD+U=";
        }
      ];
      # live link to the config/vscode checkout, vscode's own edits land in the repo
      xdg.configFile."Code/User/settings.json".source = config.lib.file.mkOutOfStoreSymlink
        "${config.home.sessionVariables.NIXOS_FLAKE}/config/vscode/settings.json";
    };
}
