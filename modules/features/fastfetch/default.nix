{ inputs, self, ... }:
{
  # fastfetch with its config and logo carried in the wrapper (assets/README.md for where the logo is from)
  flake.modules.nixos.fastfetch = { pkgs, ... }:
    let
      wrapped = inputs.wrappers.wrappers.fastfetch.wrap {
        inherit pkgs;
        settings = {
          "$schema" = "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json";
          logo = {
            type = "kitty-icat";
            source = "${../../../assets/fastfetch/logo.gif}";
            width = 60;
            height = 20;
            padding = { top = 1; left = 0; };
          };
          modules = [
            "title" "separator" "os" "host" "kernel" "uptime" "packages" "shell" "display" "de" "wm"
            "wmtheme" "theme" "icons" "font" "cursor" "terminal" "terminalfont" "cpu" "gpu" "memory"
            "swap" "disk" "localip" "battery" "poweradapter" "locale" "break" "colors"
          ];
        };
      };
    in
    {
      imports = [ self.modules.nixos.theming ];
      # a theme may change the logo (theme.jq), read at every run
      theme.targets.fastfetch = { filter = ./theme.jq; file = "fastfetch.json"; slots = { logo = "text"; logo_type = "text"; }; };
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "fastfetch" ''
          f=''${XDG_STATE_HOME:-$HOME/.local/state}/theme/current/fastfetch.json
          src=$(${pkgs.jq}/bin/jq -r '.source // ""' "$f" 2> /dev/null)
          if [ -n "$src" ]; then
            exec ${wrapped}/bin/fastfetch --logo-type "$(${pkgs.jq}/bin/jq -r '.type // "auto"' "$f")" --logo "$src" "$@"
          fi
          exec ${wrapped}/bin/fastfetch "$@"
        '')
      ];
    };
}
