{
  flake.modules.nixos.webdev = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      # Runtimes and package managers
      nodejs
      pnpm
      bun

      # Language servers and tooling
      typescript
      typescript-language-server
      vscode-langservers-extracted # html, css, json, eslint
      svelte-language-server
      prettier
    ];

    # Global installs (`pnpm add -g`, `npm i -g`) go to $HOME instead of the read-only store
    environment.sessionVariables = {
      PNPM_HOME = "\${HOME}/.local/share/pnpm";
      NPM_CONFIG_PREFIX = "\${HOME}/.npm-global";
    };
    environment.extraInit = ''
      export PATH="$HOME/.local/share/pnpm/bin:$HOME/.npm-global/bin:$PATH"
    '';
  };
}
