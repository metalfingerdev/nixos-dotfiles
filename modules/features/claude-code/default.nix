{ self, ... }:
{
  flake.modules.nixos.claude-code.home-manager.sharedModules = [ self.modules.homeManager.claude-code ];

  flake.modules.homeManager.claude-code = { config, lib, pkgs, ... }:
    let
      home = config.home.homeDirectory;
      flake = lib.replaceStrings [ home ] [ "~" ] config.home.sessionVariables.NIXOS_FLAKE;
      # rm -rf on the root, the home folder or this checkout, with its flags in any order
      rmRules = lib.concatMap (flags: map (target: "Bash(rm ${flags} ${target})") [ "/" "/*" "~*" "$HOME*" "${home}*" "${flake}*" ])
        [ "-rf" "-fr" "-r -f" "-f -r" "-rf --" "-fr --" ];
      # flags may come before the subcommand: `nixos-rebuild --flake .#omen switch`
      rebuildRules = lib.concatMap (sub: [ "Bash(nixos-rebuild ${sub}*)" "Bash(nixos-rebuild * ${sub}*)" ])
        [ "switch" "boot" "test" "dry-activate" ];
    in
    {
      programs.claude-code = {
        enable = true;
        package = pkgs.claude-code;
        # Claude Code writes its own settings.json (model, plugins, theme): declared values are merged into the
        # real file at activation and everything else stays. Memory is not set here: memory.text/source would
        # take over ~/.claude/CLAUDE.md, which holds my own rules.
        mutableSettings = true;
        # Rebuilds that change the running system, garbage collection and root are mine to run (AGENTS.md).
        # Building stays allowed. Prefix patterns, a best-effort guard rather than a sandbox: `sudo` also
        # needs a password, which is the real stop. Deny wins over every mode and allow rule.
        settings.permissions.deny = rebuildRules ++ rmRules ++ [
          "Bash(nix-collect-garbage*)"
          "Bash(*nix-collect-garbage*)"
          "Bash(sudo *)"
          "Bash(* sudo *)"
          "Bash(doas *)"
          "Bash(pkexec *)"
        ];
      };
      # the .desktop is Claude Code's own, written into ~/.local/share/applications by it
      xdg.mimeApps.defaultApplications."x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
    };
}
