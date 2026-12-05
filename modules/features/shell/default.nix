{ self, inputs, ... }:
{
  # zsh, everyone's shell (/etc/zshrc), with the prompt, completions and the command-line toolbox; `nix shell
  # nixpkgs#<tool>` covers anything else.
  flake.modules.nixos.shell = { config, lib, pkgs, ... }:
    let
      # Baked in at build time, not read from $NIXOS_FLAKE at run time: a terminal in a session that
      # started before a rebuild would still have the old environment.
      flake = self.lib.flakePath config;
      # The prompt, its look carried with it: catppuccin_mocha's segments (icons need a nerd font), its
      # palette swapped for terminal colours, so it follows the theme through kitty, live in every shell.
      ohMyPosh = inputs.wrappers.wrappers.oh-my-posh.wrap {
        inherit pkgs;
        theme = "catppuccin_mocha";
        settings.palette = { os = "darkGray"; blue = "blue"; pink = "magenta"; lavender = "cyan"; };
      };
      # `rebuild` also tells the island's activity (Activities.qml), which shows it while it runs and says how
      # it ended. The calls are best effort (no island running changes nothing) and the exit status is the
      # rebuild's own.
      rebuild = pkgs.writeShellScriptBin "rebuild" ''
        ipc() { quickshell ipc call activity "$@" > /dev/null 2>&1 || true; }
        ipc start rebuild Rebuilding
        if sudo nixos-rebuild switch --flake ${flake} "$@"; then
          ipc done rebuild
        else
          status=$?
          ipc failed rebuild
          exit "$status"
        fi
      '';
    in
    {
      users.defaultUserShell = pkgs.zsh;
      programs.zsh = {
        enable = true;
        enableCompletion = true;
        autosuggestions.enable = true;        # grey suggestions from history as you type
        syntaxHighlighting.enable = true;     # commands coloured valid or not
        histSize = 10000;
        # --flake without #name picks the configuration matching the hostname
        shellAliases = {
          # A canary: it only exists if this shell config applied, so `btw` answering means it did.
          btw = "echo I use NixOS btw";
          try = "sudo nixos-rebuild test --flake ${flake}";
          boot = "sudo nixos-rebuild boot --flake ${flake}";
          build = "nixos-rebuild build --flake ${flake}";
          # Delete every old generation, then rewrite the boot menu for the newest without rebuilding
          # (a rebuild would make whatever the flake checkout holds the default).
          clean = "sudo nix-collect-garbage -d && sudo /nix/var/nix/profiles/system/bin/switch-to-configuration boot";
          ls = "lsd"; ll = "lsd -l"; la = "lsd -A"; lla = "lsd -lA"; lt = "lsd --tree"; llt = "lsd -l --tree";
          cat = "bat";
          v = "nvim";
          lg = "lazygit";
          nsh = "nix-shell -p";
        };
        interactiveShellInit = ''
          # a command typed with a leading space, or repeating the last one, stays out of the history
          setopt HIST_IGNORE_SPACE HIST_IGNORE_DUPS
          export MANPAGER="sh -c 'col -bx | bat -l man -p'"
          source <(${lib.getExe pkgs.carapace} _carapace zsh)    # completions for hundreds of CLIs
          ${lib.getExe pkgs.nix-your-shell} zsh | source /dev/stdin    # nix shell / develop stay in zsh
          eval "$(${lib.getExe ohMyPosh} init zsh)"
        '';
      };

      # per-project environments from a .envrc (VS Code's direnv extension needs it on PATH too)
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
      programs.fzf = { keybindings = true; fuzzyCompletion = true; };   # Ctrl-R history, Ctrl-T files, Alt-C dirs
      programs.zoxide.enable = true;          # `z` jumps to directories by frecency
      # its colours from the terminal's, so it follows the theme
      programs.bat = { enable = true; settings.theme = "ansi"; };

      environment.systemPackages = [ rebuild ohMyPosh ] ++ (with pkgs; [
        lsd
        ripgrep
        fd
        tree
        sqlite
        uv
        shellcheck
      ]);
    };
}
