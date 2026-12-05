# Notes for AI agents (Crush, opencode, aider, ...)

This is a NixOS flake for **omen**, an HP Omen laptop (Radeon iGPU + GTX 1650 with 4 GB VRAM, Secure Boot
through lanzaboote, dual-boot with Windows). User: `admin` (`modules/users/admin`). Read `docs/layout.md` before editing.

## Layout (the dendritic pattern)

- `flake.nix` hands `modules/` to import-tree: **every `.nix` file under `modules/` is loaded**, except
  paths with a part starting with `_`. Never import files by path.
- A file publishes named NixOS modules: `flake.modules.nixos.<name>`. There is no Home Manager
  (`docs/adr/0001-no-home-manager.md`); the vocabulary is in `GLOSSARY.md`.
- `modules/features/<n>/` apps and tools, `modules/bundles/<n>/` groups of features, `modules/system/<n>/`
  services, `modules/drivers/<n>/` GPU drivers (one per card), `modules/hosts/<host>/` picks names for one machine.
- A feature is one NixOS module (copy `modules/features/vlc/default.nix`). An app with config is installed
  wrapped with it (the `wrappers` input, nix-wrapper-modules, or a config repo's `mkPackage`); session
  services are NixOS `systemd.user.services`. Nothing of ours goes in `~/.config`, except the
  `systemd.user.tmpfiles` links ADR 0001 lists.
- `modules/users/<name>/` is one person (account, git identity, ssh); `users/changeme` and `hosts/example` are
  the templates for a new person and machine (no `agent` or `ai` bundle, no secure-boot). CI builds `example`.
- Per-person values (account, git identity, ssh) live in the user's module, per-machine ones (time zone,
  omen's Radeon wrapping) in the host, as plain NixOS options. Never in shared modules. A feature's look
  (fastfetch logo, prompt theme) belongs to the feature.
  The checkout path is `environment.sessionVariables.NIXOS_FLAKE` (`self.lib.flakePath config`). Never
  hardcode `/home/<user>`.
- A new feature goes in a bundle's `imports`, and a bundle in the host's `modules` list.
- Shared modules (`system/`, `features/`, `bundles/`, `drivers/`) hold nothing one-off: a value true of one
  machine or person (a GPU build, a model sized to its VRAM, a swapfile, a URL, a wallpaper) goes in that
  host's files in `modules/hosts/<host>/`, which merge into its module.
- Dotfiles in `config/` are separate repos (hypr, kitty, nvim, quickshell, yazi, nilo-agent), pulled in as
  flake inputs and carried in their apps' wrappers (hypr: `/etc/xdg/hypr`). Do not edit them from here.

## How to check your work

```sh
nix flake check                                   # evaluates every output
nixos-rebuild build --flake .#omen                # builds, changes nothing on the running system
```

## Rules

- **Never run `nixos-rebuild switch`, `boot` or `test`, `nix-collect-garbage`, or anything with `sudo`.** The
  person applies changes themselves. Build only.
- Do not touch `modules/system/secure-boot/`, `modules/hosts/*/_hardware.nix`, `boot.*` or the NVIDIA PRIME
  settings unless asked: a mistake there can leave the machine unbootable (the EFI partition is shared
  with Windows and only 196 MB).
- No secrets, keys or tokens in the repo. Everything here is world-readable in the Nix store.
- Prefer small, reviewable diffs, with a comment saying *why* for anything non-obvious.
- Option names change on nixos-unstable. If you are unsure an option exists, check it
  (`nix eval .#nixosConfigurations.omen.options.<path>.type`) instead of guessing.

## Local AI stack (`modules/bundles/agent`)

Ollama (127.0.0.1:11434), SearXNG (:8888), Crush. Everything is bound to localhost. On omen
(`hosts/omen/ollama.nix`: CUDA, 4 GB of VRAM) models above ~3B parameters spill into RAM and slow down a lot.

## NixOS rules for agents

- Global installs are read-only (the Nix store). Never `apt`, `pip install` or `sudo`. Need a tool once:
  `nix shell nixpkgs#tool -c tool ...`. Python projects: `uv`.
- Build, never switch: `nixos-rebuild build --flake .#omen` (Crush asks before running it: its block list
  works on the command name). Crush's block list is in `features/crush`.
- Project skills live in `.claude/skills/` (`add-nix-feature`, `prompt-budget`, `thermo-nuclear-code-quality-review`, and from mattpocock/skills, MIT: `improve-codebase-architecture`, `codebase-design`, `domain-modeling`, `grilling`).
