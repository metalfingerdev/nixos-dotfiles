# Theming: one renderer, run twice

Every themed app gets its colours from one palette (the island's roles; presets in the quickshell repo's `palettes.json`), and the palette can change live, including the island's colours from an accent or the wallpaper. Each app is a **Theme target** beside its feature: one jq filter, palette in, the app's colour file out. The same filter runs at build time on `theme.palette` (the default baked into every wrapper, so a fresh install, the greeter and `nix run` are themed from the build alone) and at run time in the `theme` command on the live pick, into `~/.local/state/theme` and the paths apps read. The island decides the live palette and hands it to `theme apply`; `theme set` goes through the island while it runs.

## Considered Options

- Templates filled by two renderers (Nix `replaceStrings` and the command): two implementations of one syntax to keep in step, and no logic in a template. Rejected.
- Every preset pre-rendered, switching by symlink: no runtime code, but the island's accent and wallpaper palettes could never reach apps. Rejected.
- Runtime only (pywal/matugen): nothing themed until it has run in a session, and never the greeter. Rejected.

## Consequences

- Terminal tools have no filter of their own: kitty's 16 colours come from the palette, and fastfetch, bat (`ansi`), zsh, btop (TTY) and the oh-my-posh prompt draw with ANSI names, so they follow live.
- More files of ours in the home folder, all written or linked by `theme` because that is the only place the app reads: `~/.config/gtk-{3,4}.0/gtk.css`, `~/.config/Kvantum/Island/`, VS Code's `local.island-theme` extension, and `~/.local/state/theme/`.
- [ADR 0003](0003-theme-specs-and-generations.md) builds on this: a theme is now a palette plus per-app tweaks, the engine knows which theme is active, and a switch activates a fully rendered generation instead of writing files in place.
- GTK and Qt apps take new colours at their next start (libadwaita switches dark and light live); kitty, Hyprland, nvim, VS Code and the island change at once.
