# No Home Manager: features carry their own config

Home Manager linked config into the home folder apart from the programs that read it, so a missing link meant an app ran without its config, and every feature was split into a NixOS half and a Home Manager half. We dropped it for voidarc's shape: a **Feature** is one NixOS module, and an app with config is a wrapped package that carries it (nix-wrapper-modules, or a **Config repo**'s `mkPackage`), installed system-wide; themes come from `/etc` and the system dconf database.

## Consequences

- Three files of ours stay in the home folder, each because its app only reads there: `qt6ct.conf` and `qt5ct.conf` (qt6ct copies `/etc/xdg` once and never again) and stremio's hidden autostart entry (stremio-service only checks `~/.config/autostart`). They are `systemd.user.tmpfiles` links, not a reason to bring Home Manager back. The theme's live files are the same kind ([ADR 0002](0002-theming.md)).
- VS Code's settings and extensions come from Settings Sync, not the flake; only its launch flags (keyring, omen's GPU) are in Nix.
- Not copied from voidarc: `--impure` for the checkout path, identity in a shared feature, `credential.helper = store`.
