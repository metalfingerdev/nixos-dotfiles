# Everyday use

[Docs](README.md)

Commands assume the repo is at `~/nixos-dotfiles`. Inside it, `.#omen` works in place of
`~/nixos-dotfiles#omen`.

## Applying changes

| Command | What it does |
|---------|--------------|
| `sudo nixos-rebuild switch --flake ~/nixos-dotfiles#omen` | Build, activate now, and make it the boot default (alias `rebuild`) |
| `sudo nixos-rebuild boot --flake ~/nixos-dotfiles#omen` | Build and make it the boot default, but keep running the current system until reboot (alias `boot`) |
| `sudo nixos-rebuild test --flake ~/nixos-dotfiles#omen` | Activate now but don't add a boot entry: a reboot brings back the old system (alias `try`) |
| `nixos-rebuild build --flake ~/nixos-dotfiles#omen` | Just build, leaving a `./result` link (alias `build`) |

Use `boot` and reboot for changes to the kernel, bootloader, display manager or Hyprland itself.
`switch` is fine for packages, apps and dotfiles.

Without `#name`, `nixos-rebuild` builds the system named after the hostname (`omen` here, `home` on
the gaming PC). The aliases rely on that, so they work on both machines.

## Rolling back

```sh
sudo nixos-rebuild switch --rollback      # back one generation, right now
nixos-rebuild list-generations            # what exists
```

Or pick an older entry in the boot menu at startup. To go back to a specific generation for good, check
out the matching commit of this repo and rebuild.

## Updating

Nothing updates on its own; `flake.lock` holds every input at a fixed commit. To see what you're pinned
to: `nix flake metadata ~/nixos-dotfiles`.

| Input | What updating it changes |
|-------|--------------------------|
| `nixpkgs` | Every package, the kernel, Hyprland (nixos-unstable) |
| `wrappers` | How kitty, fastfetch and oh-my-posh are wrapped with their config |
| `lanzaboote` | Secure Boot signing |
| `flake-parts`, `import-tree` | How the repo is assembled; nothing on the system by themselves |
| `hypr`, `kitty`, `nvim`, `quickshell`, `yazi` | Your [dotfile repos](dotfiles.md) on GitHub |

omen's VS Code settings are linked live from `config/vscode`, so they never need updating.

### One input at a time

Updating inputs one by one means that if something breaks, you know which one did it.

0. Start clean.

```sh
cd ~/nixos-dotfiles
git status        # nothing uncommitted
git pull
```

1. The loop, for each input:

```sh
nix flake update nixpkgs                               # one input, by name
build                                                  # build without applying
nix store diff-closures /run/current-system ./result   # what changed
boot && reboot                                         # or `rebuild` for small changes
```

Once it works, `git commit -am "update nixpkgs" && git push`. Push only what works: the gaming PC
builds whatever is pushed. If it's broken, pick the previous
generation in the boot menu, `git restore flake.lock`, and `boot` again.

2. In this order:

1. `nixpkgs`: the big one; use `boot` and reboot, since it usually brings a new kernel and
   Hyprland. Then:
   - If Hyprland moved to a new minor version, the rebuild still works but warns "hypr-window-rotate
     … is for Hyprland 0.57, but nixpkgs has …": the plugin is left out, so windows don't rotate until
     you bump it. In `modules/features/hyprland/default.nix`, set `version` to the matching tag from
     github.com/dox187/hypr-window-rotate/tags (without the `v`) and `hash = lib.fakeHash;`, `build`,
     and paste the hash the error prints.
   - `sudo sbctl verify`: the NixOS files signed ([which ones](secure-boot.md#checking-it)).
2. `wrappers`: `rebuild` is enough.
3. `lanzaboote`: `boot`, then `sudo sbctl verify` before rebooting.
4. `flake-parts`, then `import-tree`: just `build`. If `diff-closures` prints nothing, nothing
   changed: commit the lock and move on.
5. Your dotfile repos, only after you've pushed changes to them:
   `nix flake update hypr quickshell` (whichever you changed), `rebuild`, then Super + R for Hyprland
   and the island.

3. Optional:

- The VS Code marketplace extensions (`qt-core`, `qt-qml`, `bun-vscode`) are pinned by version and hash
  in `modules/features/vscode/default.nix`. Bump them the same way as the plugin, with `lib.fakeHash`.
- Once everything works, `clean` deletes every older generation and rewrites the boot menu.

4. The gaming PC gets what you pushed with `git pull && rebuild` in `~/nixos-dotfiles` there.

### Everything at once

```sh
nix flake update            # every input
boot && reboot
```

Faster, but if something breaks you won't know which input did it: then restore `flake.lock` and go one
at a time.

## Cleaning up

Old generations keep their packages in the store until you delete them.

The `clean` alias deletes every old generation (`sudo nix-collect-garbage -d`) and rewrites the boot
menu (the second command below). That leaves no rollback, so run it once the system is known good. To
keep the last 14 days instead, by hand:

```sh
sudo nix-collect-garbage --delete-older-than 14d    # system generations older than 14 days
sudo /nix/var/nix/profiles/system/bin/switch-to-configuration boot   # rewrite the boot menu without them
nix store optimise                                  # hard-link identical files (frees space)
```

How big is the system? `nix path-info -Sh /run/current-system`.

## Finding and trying packages

```sh
nix search nixpkgs ripgrep           # search (slow the first time)
nix shell nixpkgs#ripgrep nixpkgs#fd # a shell with these, gone when you exit
nix run nixpkgs#cowsay -- hello      # run one without installing
```

To keep a package, add it to a module (see [Repo layout: adding a feature](layout.md#adding-a-feature))
and rebuild.

## Dev shells

For a project, a `flake.nix` with a dev shell:

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  outputs = { nixpkgs, ... }:
    let pkgs = nixpkgs.legacyPackages.x86_64-linux; in {
      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = [ pkgs.nodejs_22 pkgs.pnpm ];
      };
    };
}
```

Then either `nix develop` to enter it, or `echo "use flake" > .envrc && direnv allow` to have it load
whenever you `cd` in (and in VS Code, through the direnv extension).

## Reinstalling omen

1. Boot the NixOS installer and install as usual (partitions, a user, a network connection). A minimal
   install is enough: this repo brings everything else.
2. After the first boot, get the repo:

   ```sh
   nix-shell -p git --run "git clone https://github.com/metalfingerdev/nixos-dotfiles ~/nixos-dotfiles"
   ```

3. Replace the hardware config, since a fresh install has new disk IDs:

   ```sh
   cd ~/nixos-dotfiles
   nixos-generate-config --show-hardware-config > modules/hosts/omen/_hardware.nix
   git add modules/hosts/omen/_hardware.nix
   ```

4. Secure Boot keys won't exist yet, so follow [Secure Boot: setting it up from scratch](secure-boot.md#setting-it-up-from-scratch):
   build without `secure-boot` first.
5. Build:

   ```sh
   sudo nixos-rebuild boot --flake ~/nixos-dotfiles#omen \
     --option experimental-features 'nix-command flakes'
   reboot
   ```

   The `--option` is only needed this once; after this build `core` turns flakes on for good. Omen's
   Ollama comes from the NixOS CUDA cache, which a fresh install doesn't know yet, so add the two cache
   flags from [A new machine](new-machine.md#ollama-on-a-new-machine) to this build too, or it compiles
   Ollama and runs out of disk.
6. Set your password with `passwd` if the account is new, and get your GitHub SSH key back to
   `~/.ssh/id_ed25519_github` (the `ssh` module, from `users/admin`, points GitHub at it).
7. Clone the dotfile repos into `config/` if you want to edit them
   ([Dotfiles: on a fresh machine](dotfiles.md#on-a-fresh-machine)).

Only omen live-links `config/vscode`
([Dotfiles](dotfiles.md#live-linked-vs-code-settings-optional)), so clone it only if you link
VS Code's settings the same way.

## Dotfiles

Your dotfiles are separate repos pulled in as inputs, so editing them has its own loop. See
[Dotfiles](dotfiles.md).

Next: [Repo layout](layout.md)
