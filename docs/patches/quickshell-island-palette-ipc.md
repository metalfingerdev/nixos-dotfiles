# Spec for the quickshell repo: the island follows any theme

For [ADR 0003](../adr/0003-theme-specs-and-generations.md). Two changes to the quickshell repo, in this order.

## 1. Name the theme it hands over (ready: `quickshell-theme-identity.patch`)

`modules/services/AppTheme.qml` adds `source` (`Config.source`: `preset`, `accent` or `wallpaper`) and
`name` (`Config.name` for a preset, else `""`) to the JSON it pipes to `theme apply -`. The payload only
changes when the palette, the source or the preset does, so it sends nothing extra. Checked offscreen: an
accent palette sends `source: accent, name: ""`; switching to the nord preset sends `name: nord` and nord's
roles. Apply in config/quickshell with `git apply ../../docs/patches/quickshell-theme-identity.patch`, push,
then `nix flake update quickshell` here.

## 2. Take a whole theme (not written yet)

Today `quickshell ipc call island palette <name>` takes a preset name only, so `theme set <your theme>`
renders every app without the island, the island keeps its own colours, and its next palette change
replaces yours. The smallest change:

- **A `custom` source in `Config`.** `Config.source = "custom"` with `Config.custom` holding a full palette
  (the 14 roles and `dark`, as hex strings) and `Config.name` the theme's name; `current` returns it as is
  (no generation, contrast setting still applied). Persisted in `~/.config/island/settings.json` like the
  others.
- **An IPC call** in `island/Ipc.qml`: `function theme(json: string): string` that parses
  `{ name, dark, <roles> }`, refuses anything missing a role (`Registry.wrong`), sets `Config.custom`,
  `Config.name` and `Config.source = "custom"`, and returns `""`. AppTheme then hands it back with
  `source: "custom"` and the name, so the engine applies that theme's tweaks.
- **The picker.** `views/Theme.qml` lists user themes from `theme list --json` (a `Process`, run when the view
  opens; entries with `source: "user"`), showing each by `label`. Picking one runs
  `theme show <name>` for its resolved palette and calls the same path as the IPC.

On the engine side (nixos-dotfiles), once the island has the call: `theme set <name>` for a non-preset sends
`theme show <name>`'s palette through `quickshell ipc call island theme '<json>'` instead of rendering
alone, and drops its "the island can't take it" note.
