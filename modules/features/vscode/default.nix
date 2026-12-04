{ self, ... }:
{
  flake.modules.nixos.vscode.home-manager.sharedModules = [ self.modules.homeManager.vscode ];

  flake.modules.homeManager.vscode = { lib, pkgs, ... }:
    {
    # mkhl.direnv needs direnv on PATH. features/shell enables it too; mkDefault keeps this feature self-contained.
    programs.direnv = {
      enable = lib.mkDefault true;
      nix-direnv.enable = lib.mkDefault true;
    };

    # the nix extension's language server and formatter
    home.packages = [ pkgs.nil pkgs.nixpkgs-fmt ];

    # no settings.json here: whose settings they are is the user's call (users/admin/vscode.nix links them live)

    programs.vscode = {
      enable = true;
      package = lib.mkDefault pkgs.vscode-fhs; # the FHS build: marketplace extensions with binaries crash otherwise
      # What every machine of this flake needs: Nix, Lua (hypr's config), QML (the island), and the basics.
      # Language extras (Python, web) belong to the user (see users/admin/vscode.nix).
      profiles.default.extensions = (with pkgs.vscode-extensions; [
        jnoortheen.nix-ide
        mkhl.direnv
        sumneko.lua
        christian-kohler.path-intellisense
        editorconfig.editorconfig
        tamasfe.even-better-toml
        redhat.vscode-yaml
      ]) ++ pkgs.vscode-utils.extensionsFromVscodeMarketplace [
        # Not packaged in nixpkgs
        {
          publisher = "theqtcompany";
          name = "qt-core";
          version = "1.16.0";
          hash = "sha256-6NBWsK7ljx7Ie3xvOrjBClyvwQP1UltCna1jQHJST5U=";
        }
        {
          publisher = "theqtcompany";
          name = "qt-qml";
          version = "1.16.0";
          hash = "sha256-QWjUSbBtHIdxYZyRBDn64HXhvSwhgzm7DjDaed6lNds=";
        }
      ];
    };

  };
}
