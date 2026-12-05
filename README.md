# nixos-dotfiles

My NixOS config for a laptop that dual-boots Windows 11: a Hyprland desktop with a Quickshell bar (the
island), Secure Boot through lanzaboote, and every app installed with its own config (no Home Manager:
[ADR 0001](docs/adr/0001-no-home-manager.md)).

To use it on your own machine, copy one user module and one host folder ([a new machine](docs/new-machine.md),
[dual-booting](docs/dual-boot.md)).

It's a flake built on the dendritic pattern ([layout](docs/layout.md)): every `.nix` file under `modules/`
is loaded automatically and publishes one named module, modules are grouped into bundles, and each host
lists the names it wants.

## Rebuilding

```sh
sudo nixos-rebuild switch --flake ~/nixos-dotfiles#omen   # apply now
sudo nixos-rebuild boot --flake ~/nixos-dotfiles#omen     # apply on next boot
nixos-rebuild build --flake ~/nixos-dotfiles#omen         # build only
```

The aliases `rebuild`, `boot`, `build` and `try` do the same without `#omen`: with no name,
`nixos-rebuild` uses the host named after the machine's hostname.

## Layout

- `modules/hosts/<host>/`: one folder per machine (`omen`, `home`, `vm`, and `example` as the template)
- `modules/users/`: one module per person (`admin`, and `changeme` as the template)
- `modules/system/`: services every machine may need
- `modules/bundles/`: groups of features
- `modules/features/`: one app or tool each
- `modules/drivers/`: GPU drivers, one per card
- `config/`: the dotfile repos, each its own git repo and a flake input (ignored here)
- `docs/`: documentation, starting at [docs/README.md](docs/README.md)
