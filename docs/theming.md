# Theming

[Docs](README.md)

Every themed app (kitty and the terminal tools that use its colours, Hyprland, Neovim, GTK, Qt, VS Code, the
island, the lock and login screens, the wallpaper, the boot splash) takes its colours and look from one theme.
The `theme` command decides which; the island's picker runs it, and shows what it applied. How it works:
[ADR 0002](adr/0002-theming.md), [ADR 0003](adr/0003-theme-specs-and-generations.md),
[ADR 0004](adr/0004-the-engine-decides.md). The rules every app and theme follow: the
[theming contract](theming-contract.md).

## The looks

| Theme | What it is |
|-------|------------|
| `mocha` (default) | voidarc's catppuccin mocha (mauve): catppuccin GTK, Papirus, Bibata, FiraMono, a see-through kitty, the NixOS mocha wallpaper |
| `marin` | the island look this desktop started with, amber on near-black: adw-gtk3, macOS cursor, Inter, liquid glass, the Marin pictures |
| `colorshift` | diinki's retro-futurism: diinki-retro-dark GTK, Maple Mono, square and flat, lilac and beige |
| `aero` | diinki's Frutiger Aero: diinki-aero GTK, Crystal Remix icons, glossy glass, light blue |
| `retro` | diinki's linux-retroism: Classic Platinum GTK, Retroism icons, Charcoal and Monaco, square, a dark terminal |

Each look has another side, light or dark: `latte` (Mocha's: Catppuccin Latte), `marin-light`, `colorshift-light`,
`aero-dark` and `retro-dark`. A side `extends` its look and names it in `variantOf`, changing only what differs (the
palette, the GTK theme and icons where the look has both, `null` to drop a dark-only exception). The island's
picker shows the five looks; its Dark theme tile turns the current one to its other side.

A theme changes more than colours: every target has slots for its look too (Hyprland's rounding, gaps and
shadow, kitty's font and opacity, the island's shape, glass and fonts, the desktop's GTK theme, icons, cursor
and fonts, the wallpaper). `theme slots <target>` lists them with their kind (colour, number or text). Every
theme is a folder in the `themes` repo (config/themes): `themes/<name>/theme.json` (its palette, the look of
every app, what it needs from nixpkgs) beside its own pictures; `modules/system/theme/looks.nix` installs what
they all need. Each one is complete: it names every look setting of every app (`tests/complete.js` there
checks it), so switching never leaves the last theme's look behind. A theme's wallpaper, lock screen, login screen and profile picture (any of PNG, JPEG, WebP,
GIF, AVIF, HEIC) and fastfetch's logo come with it; a lock picture it doesn't name is its wallpaper. The
themes' wallpapers show in the island's picker.

What a theme doesn't set stays yours: the island's settings it leaves alone (say its shape) are the ones in
`~/.config/island/settings.json`, whatever the theme.

## Changing a theme in the island

A change you make in the island to something the theme sets (a colour from your accent or the wallpaper,
contrast, a role, the island's roundness or glass, the wallpaper, a picture) shows on the island at once,
and after a pause becomes that theme's **tweak**: every app follows, and the theme keeps it. Switch away and
back and it's still there; another theme keeps its own. Tweaks are files in `~/.local/share/theme/tweaks/`,
laid over the theme:

```sh
theme tweak '{"apps": {"kitty": {"background_opacity": 0.8}}}'   # the current theme's
theme tweak '{"apps": {"kitty": {"background_opacity": null}}}'  # null takes one away
theme tweak --clear [<theme>]                                     # all of them
theme export [<theme>]                                            # as Nix, for your user module
```

`theme export` prints a `theme.themes.<name> = { ... };` line: paste it into `modules/users/<you>/` and the
tweak is part of the build (then `theme tweak --clear`).

## The boot splash

`theme.boot.splash = true;` in a host (omen has it) shows the NixOS snowflake in its own blues, breathing on
black, while the machine starts, and keeps the kernel's and systemd's text off the screen. It doesn't follow
the themes: it is built into the boot image, which a live switch can't reach, so it stays neutral.

## Using it

```sh
theme list                 # the themes there are
theme set marin             # switch (every app, the island included)
theme show marin            # what marin resolves to: its palette and every app's tweaks
theme slots kitty          # what a theme may tweak in kitty
theme validate             # resolve and render every theme without switching
theme back                 # the theme before this one
theme reset                # back to the build's default
theme status               # how the last switch went, app by app (failures are in journalctl -t theme)
```

A switch reloads only the apps whose file changed.

## Tuning a theme: three levels

A theme is a palette, its tokens and a few per-app exceptions ([the contract](theming-contract.md)). Colours
are `#rrggbb`, `@role` (one of the palette's roles, so the tweak still follows the theme) or `mix(a,b,t)`
(t from 0 to 1, a and b any such value).

1. **A role**, and every app follows: `palette.bad = "#bf616a"`.
2. **A token**, and every app that uses it follows: `tokens.shape.radius = 6` rounds Hyprland's windows, the
   island and Neovim's floats alike; `tokens.surfaces.island = "matte"` makes the island solid.
3. **One slot of one app**: kitty's `color1`, Hyprland's `active_border` (`theme slots` lists them all).

```sh
theme tweak '{"tokens": {"shape": {"radius": 6}}}'         # the current theme's corners, everywhere
theme tweak '{"tokens": {"surfaces": {"island": "matte"}}}' # its island, solid (a material it names)
```

### Example: kitty's red on Marin, in Nix

In your user module (`modules/users/<you>/`), not a shared one:

```nix
theme.themes.marin.apps.kitty.color1 = "#ff5555";
theme.themes.marin.apps.kitty.cursor = "@warn";               # follows Marin's warn
theme.themes.marin.apps.kitty.color8 = "mix(@surface,@text,0.35)";
```

A name that is a preset tunes the preset; a new name makes a new theme:

```nix
theme.themes.marin-soft = { label = "Marin, soft"; extends = "marin"; palette.bad = "mix(@bad,#ffffff,0.2)"; };
```

The build renders every theme through every app, so a bad value or a broken filter fails `rebuild`, not a
switch. A tweak for a slot that doesn't exist is a warning.

`_generated` tweaks a palette sent without a theme's name (`theme apply`).

### Example: the same, as your own theme (no rebuild)

```sh
theme new marin-mine --from marin        # ~/.local/share/theme/themes/marin-mine.json
theme edit marin-mine                   # opens it in $EDITOR, then validates it
theme set marin-mine
```

```json
{
  "label": "Marin (mine)",
  "extends": "marin",
  "palette": { "bad": "#bf616a" },
  "apps": {
    "kitty": { "color1": "#ff5555", "cursor": "@warn", "color8": "mix(@surface,@text,0.35)" },
    "nvim":  { "primary": "@good" }
  }
}
```

Your themes live in `~/.local/share/theme/themes/`, one file each; a file named after a shipped theme
replaces it for you. `theme list` marks yours, and the island lists them with the rest.
