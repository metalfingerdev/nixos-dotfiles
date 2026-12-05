# Dotfiles

[Docs](README.md)

Each config is its own public repo. Hyprland, kitty, Neovim, Quickshell and yazi are pulled in as
flake inputs. VS Code's settings are optionally
synced by [Settings Sync](#vs-code).

| Repo | Deployed to | Used by feature |
|------|-------------|-----------------|
| [metalfingerdev/hypr](https://github.com/metalfingerdev/hypr) | `/etc/xdg/hypr` | `hyprland` |
| [metalfingerdev/kitty](https://github.com/metalfingerdev/kitty) | kitty's wrapper (`--config`) | `kitty` |
| [metalfingerdev/nvim](https://github.com/metalfingerdev/nvim) | nvim's wrapper (runtime path, `-u`) | `neovim` |
| [metalfingerdev/quickshell](https://github.com/metalfingerdev/quickshell) | quickshell's wrapper (`QS_CONFIG_PATH`) | `quickshell` |
| [metalfingerdev/yazi](https://github.com/metalfingerdev/yazi) | yazi's wrapper (`YAZI_CONFIG_HOME`) | `yazi` |

## How they get in

Each is a flake input in `flake.nix`:

```nix
quickshell = { url = "github:metalfingerdev/quickshell"; inputs.nixpkgs.follows = "nixpkgs"; };
```

The config stays plain files, and the app's wrapper points at them in the store, so nothing is linked
into `~/.config` ([ADR 0001](adr/0001-no-home-manager.md)):

```nix
wrapProgram $out/bin/quickshell --set-default QS_CONFIG_PATH ${self}    # the quickshell repo's flake.nix
```

nvim, quickshell, yazi and nilo-agent also have a `flake.nix` of their own. Its `lib.mkPackage pkgs` is the
app wrapped with its config and the programs that config calls (the island's cliphist and hyprpicker,
Neovim's ripgrep and gcc...), and the feature installs that, so this repo keeps no such list and
a config can't call a program that isn't there. They follow this flake's nixpkgs: one of each. Nobody
needs the `flake.nix`: without Nix, clone the repo into `~/.config` and install the programs from its
README. kitty has none to list, so it stays `flake = false` ("just the files") and the kitty feature wraps it.

Working copies are checked out in `config/<name>/`, each with its own git history and an `origin` on
GitHub. This repo ignores `config/` (`.gitignore`), so they never show up in its `git status`.

## Editing a config

`flake.lock` pins each repo to one commit, and `~/.config/<name>` is a read-only copy of that commit.
So an edit reaches the system in four steps:

```sh
cd $NIXOS_FLAKE/config/quickshell
# edit...
git commit -am "what changed" && git push

cd ~/nixos-dotfiles
nix flake update quickshell          # move the pin to what you just pushed
rebuild                              # or: sudo nixos-rebuild switch --flake .#omen
```

Then commit `flake.lock` in this repo. For Hyprland or the island, press Super + R after the rebuild.

Name the input in `nix flake update`. Without a name it updates every input, nixpkgs included.

## Trying changes without committing

While you're iterating, point the build at your working copy for one rebuild:

```sh
sudo nixos-rebuild switch --flake ~/nixos-dotfiles#omen \
  --override-input quickshell path:$NIXOS_FLAKE/config/quickshell
```

That uses the files exactly as they are on disk (uncommitted edits too) and doesn't touch `flake.lock`.
Repeat `--override-input` for several repos at once. Once it's right, commit, push and
`nix flake update` as above, or the next normal rebuild goes back to the pinned version.

For Quickshell there's an even faster loop: run your working copy directly with
`qs -p $NIXOS_FLAKE/config/quickshell` (see that repo's README).

## On a fresh machine

The inputs come from GitHub, so a fresh clone of this repo builds without `config/`. To edit them, clone
them back in (vscode too, if you link its settings live):

```sh
cd ~/nixos-dotfiles
for n in hypr kitty nvim quickshell yazi vscode; do git clone git@github.com:metalfingerdev/$n.git config/$n; done
```

## VS Code

VS Code's settings, keybindings and extensions come from its own Settings Sync once you sign in, not from
this flake. `modules/features/vscode` only says how it starts (sign-ins in GNOME Keyring) and installs the
tools extensions call; omen keeps it on the Radeon (`hosts/omen/radeon.nix`).

fastfetch isn't a repo: its config and logo are in `modules/features/fastfetch` (the picture in `assets/`).

The island takes one value from here, `NIXOS_FLAKE` (the quickshell repo's README, "From the environment"). hypr loads a machine's own files from `config/hypr/hosts/<hostname>/`, after its generic `modules/`, so they can override any Hyprland setting, and needs nothing from a host here.

## Adding another config repo

1. Create the repo on GitHub and push the config to it (its files at the top level).
2. Add an input to `flake.nix`: `foo = { url = "github:metalfingerdev/foo"; flake = false; };` (or a flake that follows `nixpkgs`, if it lists programs, like the others)
3. In the feature, take `inputs` in the file's arguments and hand `inputs.foo` to the app's wrapper
   (its config flag or variable).
4. `nix flake lock`, then rebuild.
5. Optionally `git clone` it into `config/foo` to edit it there.

Next: [Secure Boot](secure-boot.md)
