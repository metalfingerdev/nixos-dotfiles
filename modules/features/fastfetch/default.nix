{ inputs, ... }:
{
  # fastfetch with its config and logo carried in the wrapper (assets/README.md for where the logo is from)
  flake.modules.nixos.fastfetch = { pkgs, ... }: {
    environment.systemPackages = [
      (inputs.wrappers.wrappers.fastfetch.wrap {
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
      })
    ];
  };
}
