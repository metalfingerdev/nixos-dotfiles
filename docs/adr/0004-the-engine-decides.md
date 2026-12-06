# The engine decides; a theme is everything it sets

[ADR 0003](0003-theme-specs-and-generations.md) left two deciders: the island picked the palette (presets,
accent, wallpaper) and handed it to the engine, which knew the themes, tweaks and pictures. They met only
through preset names, so a person's own theme couldn't reach the island; the island's look and the pictures
were merged into the island's own settings, outside any generation, so `theme back` couldn't undo them; and
"only when the theme changes" markers kept a login's re-send from replacing a picked wallpaper, which raced
awww at login and put the wrong wallpaper up.

Now the `theme` command decides which theme is on. The island is a producer and a consumer like the rest: its
picker runs `theme set`, it reads its palette (`current/spec.json`), look (`island.json`), pictures and
wallpaper from the current generation when the engine pings it (`qs ipc call theme changed`), and it lists
themes with `theme list --json`. Without the engine it runs alone on a built-in palette.

A theme lives in one place: `themes/<name>/theme.json` in the `themes` repo, beside its pictures. Three layers
make the theme that is applied, the last winning: that file, `theme.themes` in Nix, and the person's tweak
file (`~/.local/share/theme/tweaks/<name>.json`). A change made in the island to something the theme sets
(its colours from an accent or the wallpaper, a look setting, the wallpaper, a picture) previews on the island
and, after a pause, is written there with `theme tweak`; `theme export` turns it into Nix. Settings a theme
doesn't set stay the person's, in the island's own settings file. Accent and wallpaper colours recolour the
active theme (its look stays), kept as its `roles` with their `source`.

## Considered Options

- Keep the island as the decider and give it a palette IPC: two brains stay, and the island would need the
  engine's whole theme model to take a person's theme. Rejected.
- The theme always wins over the island's settings: every switch overwrites changes made in the island.
  Rejected for per-theme tweaks.
- Write tweaks into the person's Nix module from the island: needs a rebuild to apply and a checkout to
  write into. Rejected for a file plus `theme export`.

## Consequences

- Look and picture targets render only what the theme sets, with the slot each setting came from, so the
  island can send a change back to the right slot.
- `theme` runs one at a time (flock): the island may send two tweaks close together.
- A switch reloads only targets whose file changed (or that read other files, `always`); each reload's result
  is in `status.json` (`theme status`), a failure also in the journal (`journalctl -t theme`).
- The build's fixed settings (`/etc` GTK settings, the system dconf database, the cursor variables) come from
  the default theme's own desktop look.
- A boot splash (`theme.boot.splash`) is built from the default generation's `boot.json`: the boot image
  follows `theme.palette`, never a live switch.
- Contrast and role overrides made in the island are part of the theme's colours now, so they are per theme.
