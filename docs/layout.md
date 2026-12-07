# Repo layout

[Docs](README.md)

This flake follows the dendritic pattern. Every file is a small
[flake-parts](https://flake.parts) module that publishes named NixOS modules. Small
modules are grouped into bigger ones, and the host imports a handful of names. Files never import each
other by path.

## How a file becomes a module

`flake.nix` hands the whole `modules/` folder to [import-tree](https://github.com/vic/import-tree):

```nix
outputs = inputs:
  inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
```

import-tree loads every `.nix` file under `modules/`, in any subfolder, except paths with a part
starting with `_` (e.g. `_notes.nix` or `_old/`). Folders are only for you to find things.

Each file publishes modules under a name:

```nix
# modules/features/vlc/default.nix
{
  flake.modules.nixos.vlc = { pkgs, lib, ... }: {
    environment.systemPackages = [ pkgs.vlc ];
    xdg.mime.defaultApplications = lib.genAttrs [ "video/mp4" ... ] (_: "vlc.desktop");
  };
}
```

`flake.modules.nixos.<name>` is a NixOS module, and a feature is always one of them, one name. There is no
Home Manager ([ADR 0001](adr/0001-no-home-manager.md)): an app with config is installed as a wrapped package
that carries it (`kitty`, `fastfetch`, `neovim`, `quickshell`), so it can't run without it, and nothing of
ours is linked into `~/.config`. The words used here are in [GLOSSARY.md](../GLOSSARY.md).

## From host to feature

The host imports a dozen names:

```nix
# modules/hosts/omen/default.nix
flake.nixosConfigurations.omen = inputs.nixpkgs.lib.nixosSystem {
  modules = with self.modules.nixos; [
    omen                # this machine: hardware, hostname, stateVersion
    admin               # me: account and git identity, from users/
    secure-boot         # lanzaboote instead of plain systemd-boot
    radeon-vega-cezanne     # GPU drivers, one per card
    geforce-gtx-1650-mobile
    amd2nvidia-gpu-offload
    zram                # compressed swap in RAM
    desktop             # everything for a working desktop
    terminal            # from bundles/
    development
    apps
    media
    editing
    agent
    ai
  ];
};
```

Each of those imports more names, down to single features:

- `desktop`: `core` (`bootloader`, `nix`, `nix-ld`, `etc-nixos`), `session`, `hyprland`
  (which brings `awww`, `quickshell` and what its binds start: `kitty`, `yazi`, `firefox`, `fastfetch`,
  `utils`), `audio`, `network`, `bluetooth`, `power`, `usb`, `theme`
- `terminal`: `kitty`, `shell`, `yazi`, `fastfetch`, `utils`
- `development`: `git`, `lazygit`, `neovim`, `vscode`, `python3`, `webdev`
- `apps`: `firefox`, `vlc`, `qimgv`, `zathura`
- `media`: `stremio`, `bittorrent`
- `editing`: `audacity`, `kdenlive`, `handbrake`, `gimp`, `libreoffice`, `calibre`
- `agent`: `ollama`, `searxng`, `crush`, `nilo-agent`
- `ai`: `claude-code`, `antigravity`

The gaming PC's host, `modules/hosts/home/default.nix`, picks from the same names: `home`, `admin`,
`desktop`, `gaming` and `terminal`. It leaves out `secure-boot`, so it boots plain systemd-boot.

A group is just a module that imports others:

```nix
# modules/bundles/development/default.nix
{ self, ... }:
{
  flake.modules.nixos.development.imports = with self.modules.nixos; [
    git
    lazygit
    neovim
    ...
  ];
}
```

## The folders

| Folder | Holds |
|--------|-------|
| `modules/parts.nix` | flake-parts setup: enables `flake.modules`, sets the system to `x86_64-linux` |
| `modules/lib/` | helpers for the other modules, under `self.lib`: `optionalPatch` applies a patch only while it still matches, `flakePath` is the checkout as `~/…` (one helper per file, merged into `flake.lib` by parts.nix) |
| `modules/hosts/<host>/` | `default.nix` (the `nixosConfigurations` entry and its list) and `<host>.nix` (what only that machine has, as the module `<host>`) |
| `modules/users/<name>/` | one person each: the account and git identity (`admin`, and the template `changeme`) |
| `modules/system/core/` | what every machine needs, split into `bootloader.nix`, `nix.nix`, `etc-nixos.nix`, with `default.nix` grouping them as `core` |
| `modules/system/desktop/` | `desktop`: core plus everything for the graphical session |
| `modules/system/<name>/` | one system service each: audio, network, bluetooth, power, usb, sshd, secure-boot, session, nix-ld, auto-upgrade, zram |
| `modules/system/theme/` | the theme engine, the looks it installs, and the build's defaults (cursor, GTK, Qt, fonts) from the default theme |
| `modules/bundles/<name>/` | bundles of features: terminal, development, apps, media, editing, gaming, agent, ai |
| `modules/features/<name>/` | one app or tool each, with any small files it needs beside it (e.g. the Hyprland plugin patch) |
| `modules/drivers/<name>/` | GPU drivers, one per card: radeon-vega-cezanne, geforce-gtx-1650-mobile, amd2nvidia-gpu-offload |

What each one sets: [What's installed](whats-installed.md).

A shared module holds nothing that is only true of one machine or person: a GPU build, a model sized to
its VRAM, a swapfile, a URL or a wallpaper goes in that host's own files beside its `default.nix`, which
merge into its module (see `modules/hosts/omen/`).

## Adding a feature

1. Create `modules/features/<name>/default.nix`, one NixOS module:

   ```nix
   {
     flake.modules.nixos.obsidian = { pkgs, ... }: {
       environment.systemPackages = [ pkgs.obsidian ];
     };
   }
   ```

   An app with config is installed wrapped with it: a `wrappers` input (nix-wrapper-modules) wrapper, as
   `kitty` and `fastfetch` do, or a config repo's `mkPackage`. A session service is a NixOS
   `systemd.user.services` entry (`awww`). A file an app only reads from the home folder is a
   `systemd.user.tmpfiles.rules` link, and only then (the three there are, in ADR 0001).

   An app with colours gets a theme target beside it ([ADR 0002](adr/0002-theming.md),
   [0003](adr/0003-theme-specs-and-generations.md)): a `theme.jq` (palette JSON in as `.`, the app's colour
   file out, helpers from `system/theme/jq/colour.jq`) that reads every setting through
   `c::slot($tweaks; "<slot>"; <default>)`, and `theme.targets.<n> = { filter = ./theme.jq; file = "<n>.conf";
   reload = "..."; slots = [ ... ]; }` listing those slot names, importing `self.modules.nixos.theming`. Its
   wrapper includes `${config.theme.default}/share/theme/default/<file>`, then
   `~/.local/state/theme/current/<file>`; an app that reads one fixed path sets `path`, which tmpfiles link into
   `current` (`mode = "link"`), or which `theme` copies into on every switch (`mode = "copy"`, for an app that
   can't follow a link). `tests/theme/regress.sh` checks a filter renders
   exactly what it did before when nothing tweaks it.

2. `git add` the new folder. A flake can't see untracked files.
3. Add the name to a bundle in `modules/bundles/` (or to `system/desktop` if it's part of the desktop),
   or straight to the host's list.
4. `rebuild`.

## Adding a bundle

Create `modules/bundles/<name>/default.nix` with an `imports` list, like `development` above. It can also
add packages of its own:

```nix
flake.modules.nixos.music = { pkgs, ... }: {
  imports = with self.modules.nixos; [ spotify ];
  environment.systemPackages = [ pkgs.cava ];
};
```

`git add` it and put its name in the host's list.

## Removing something

Take its name out of whichever list includes it and rebuild. Keep the file if you might want it back:
`luarocks`, `sshd` and `auto-upgrade` (in no list) sit there for exactly this reason, and omen leaves out the `gaming` bundle that
`home` uses.

## Dotfiles in a feature

Features that carry a config folder read it from a flake input, not from a path in this repo, and hand it
to the app's wrapper:

```nix
{ inputs, ... }:
{
  flake.modules.nixos.kitty = { pkgs, ... }: {
    environment.systemPackages = [
      (inputs.wrappers.wrappers.kitty.wrap { inherit pkgs; extraConfig = "include ${inputs.kitty}/kitty.conf"; })
    ];
  };
}
```

See [Dotfiles](dotfiles.md) for how those inputs work.

## Adding a user

A person is a module in `modules/users/<name>/`: the account, their git identity and ssh. Copy `modules/users/changeme`, set `user` in it, `git add` it, and list the name in each host
they use. The module is named after the account, so `admin`'s is `admin`.

## Per-person and per-machine values

There is no custom option layer: a host or person sets them with NixOS's own options.

- The account, git identity and ssh: `users.users.<name>`, `programs.git.config.user` (`/etc/gitconfig`)
  and `programs.ssh.extraConfig`. Mine are the `admin` module (`modules/users/admin`), imported by omen
  and home; `modules/users/changeme` is the template a new person copies. No shared module needs the
  user's name. A feature's look (fastfetch's logo, the prompt theme) is the feature's, not the person's.
- Where this repo is checked out: `environment.sessionVariables.NIXOS_FLAKE`, defaulting to
  `~/nixos-dotfiles` (`system/core`). Nix only sees a store copy of the flake, so this is the one
  value that has to be stated. The rebuild aliases, the agents and the quickshell unit read it at build
  time (`self.lib.flakePath`).
- Machine-only settings go in the host. A host can split these into files beside it, because they all
  merge into its one module: `omen/radeon.nix` wraps VS Code and Antigravity to stay on the Radeon (an
  overlay, so the features wrap omen's versions). `time.timeZone` is set per host. Screens and keyboards are the
  hypr repo's: `hosts/<hostname>/`.
- Pictures: the island ships its defaults (the quickshell repo's `assets/`); people change them in its
  Settings, which fall back to the defaults.

## Using these modules from another flake

Not yet: this repo is clone-only. `flake.modules` is already an output, so
`inputs.<this flake>.modules.nixos.<name>` would work mechanically, but these block a clean export: the Hyprland plugins are pinned to this flake's nixpkgs (a consumer's own nixpkgs
only degrades them with warnings); the modules assume one user; `nix` sets `allowUnfree` and Nix settings
globally; and there's no `templates` output. Until then, copy `modules/hosts/example`.

## Adding a host

See [A new machine](new-machine.md).

Next: [What's installed](whats-installed.md)
