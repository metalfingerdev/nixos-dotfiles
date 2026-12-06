{ self, ... }:
{
  # VS Code, the FHS build (marketplace extensions with binaries crash otherwise). Settings, keybindings and
  # extensions come from Settings Sync once you sign in, not from here (docs/adr/0001). What Nix keeps is
  # what Sync can't carry: how it starts, the tools extensions call, and the theme's colours.
  flake.modules.nixos.vscode = { config, pkgs, ... }:
    let
      ext = "local.island-theme-1.0.0";
      # The "Island" colour theme as an extension, the build's colours inside. VS Code only takes an extension
      # it has installed, so the theme target installs this once; then `theme` rewrites its colour file and
      # VS Code repaints (`_watch`). Pick "Island" once in VS Code; Settings Sync keeps the choice.
      vsix = pkgs.runCommand "island-theme.vsix" { nativeBuildInputs = [ pkgs.zip ]; } ''
        mkdir -p x/extension/themes && cd x
        cp ${config.theme.default}/share/theme/default/vscode.json extension/themes/island.json
        cat > extension/package.json <<'JSON'
        ${builtins.toJSON {
          name = "island-theme"; publisher = "local"; version = "1.0.0"; displayName = "Island";
          description = "The theme's palette (nixos-dotfiles' theme)";
          engines.vscode = "^1.70.0"; categories = [ "Themes" ];
          contributes.themes = [ { label = "Island"; uiTheme = "vs-dark"; path = "./themes/island.json"; _watch = true; } ];
        }}
        JSON
        cat > extension.vsixmanifest <<'XML'
        <?xml version="1.0" encoding="utf-8"?>
        <PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011">
          <Metadata><Identity Language="en-US" Id="island-theme" Version="1.0.0" Publisher="local"/><DisplayName>Island</DisplayName><Description xml:space="preserve">The theme's palette</Description><Categories>Themes</Categories></Metadata>
          <Installation><InstallationTarget Id="Microsoft.VisualStudio.Code"/></Installation>
          <Dependencies/>
          <Assets><Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/></Assets>
        </PackageManifest>
        XML
        cat > '[Content_Types].xml' <<'XML'
        <?xml version="1.0" encoding="utf-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension=".json" ContentType="application/json"/><Default Extension=".vsixmanifest" ContentType="text/xml"/></Types>
        XML
        zip -qr $out .
      '';
    in
    {
      imports = [ self.modules.nixos.theming ];
      theme.targets.vscode = {
        filter = ./theme.jq;
        file = "vscode.json";
        path = "~/.vscode/extensions/${ext}/themes/island.json";
        mode = "copy";   # _watch watches the file, not what a link points at
        # every workbench colour it sets, and a token.<kind> per group of code
        slots = [
          "editor.background" "editor.foreground" "editorLineNumber.foreground"
          "editorLineNumber.activeForeground" "editor.selectionBackground"
          "editor.lineHighlightBackground" "editorCursor.foreground" "editorWidget.background"
          "activityBar.background" "activityBar.foreground" "activityBar.inactiveForeground"
          "activityBarBadge.background" "activityBarBadge.foreground" "sideBar.background"
          "sideBar.foreground" "sideBarSectionHeader.background" "titleBar.activeBackground"
          "titleBar.activeForeground" "titleBar.inactiveBackground" "statusBar.background"
          "statusBar.foreground" "statusBar.noFolderBackground" "tab.activeBackground"
          "tab.inactiveBackground" "tab.activeForeground" "tab.inactiveForeground"
          "editorGroupHeader.tabsBackground" "panel.background" "panel.border" "terminal.background"
          "terminal.foreground" "focusBorder" "button.background" "button.foreground" "input.background"
          "input.foreground" "dropdown.background" "list.activeSelectionBackground" "list.hoverBackground"
          "list.inactiveSelectionBackground" "badge.background" "badge.foreground" "textLink.foreground"
          "errorForeground" "editorError.foreground" "editorWarning.foreground"
          "gitDecoration.modifiedResourceForeground" "gitDecoration.untrackedResourceForeground"
          "gitDecoration.deletedResourceForeground" "terminal.ansiBlack" "terminal.ansiRed"
          "terminal.ansiGreen" "terminal.ansiYellow" "terminal.ansiBlue" "terminal.ansiMagenta"
          "terminal.ansiCyan" "terminal.ansiWhite" "terminal.ansiBrightBlack" "terminal.ansiBrightRed"
          "terminal.ansiBrightGreen" "terminal.ansiBrightYellow" "terminal.ansiBrightBlue"
          "terminal.ansiBrightMagenta" "terminal.ansiBrightCyan" "terminal.ansiBrightWhite"
        ] ++ map (k: "token.${k}") [ "comment" "keyword" "string" "number" "function" "type" "variable" "invalid" ];
        prepare = "[ -e \"$HOME/.vscode/extensions/${ext}/package.json\" ] || code --install-extension ${vsix}";
      };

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
