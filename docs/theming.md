# Theming

[Docs](README.md)

Every themed app (kitty and the terminal tools that use its colours, Hyprland's borders, Neovim, GTK, Qt,
VS Code, the login screen) takes its colours from one theme. The island picks it live (a preset, its accent
or your wallpaper); `theme` does the same from a terminal. How it works: [ADR 0002](adr/0002-theming.md),
[ADR 0003](adr/0003-theme-specs-and-generations.md).

## The looks

| Theme | What it is |
|-------|------------|
| `mocha` (default) | voidarc's catppuccin mocha (mauve): catppuccin GTK, Papirus, Bibata, FiraMono, a see-through kitty, the NixOS mocha wallpaper |
| `marin` | the teal island look this desktop started with: adw-gtk3, macOS cursor, Inter, liquid glass, the Marin pictures |
| `colorshift` | diinki's retro-futurism: diinki-retro-dark GTK, Maple Mono, square and flat, lilac and beige |
| `aero` | diinki's Frutiger Aero: diinki-aero GTK, Crystal Remix icons, glossy glass, light blue |
| `retro` | diinki's linux-retroism: Classic Platinum GTK, Retroism icons, Charcoal and Monaco, square, a dark terminal |

A theme changes more than colours: every target has slots for its look too (Hyprland's rounding, gaps and
shadow, kitty's font and opacity, the island's shape, glass and fonts, the desktop's GTK theme, icons, cursor
and fonts, the wallpaper). `theme slots <target>` lists them with their kind (colour, number or text). The
looks are defined in `modules/system/theme/looks.nix`; their GTK themes, icons, fonts and wallpapers come from
the `themes` repo (config/themes). A theme's wallpaper, lock screen, login screen and profile picture (any of PNG, JPEG, WebP, GIF, AVIF,
HEIC) and fastfetch's logo come with it; the pictures are set when you switch to the theme, not every
login, so one you pick afterwards in the island stays. The looks' wallpapers show in the island's picker.

## Using it

```sh
theme list                 # the themes there are
theme set nord             # switch (the island takes presets and hands every app the result)
theme show nord            # what nord resolves to: its palette and every app's tweaks
theme slots kitty          # what a theme may tweak in kitty
theme validate             # resolve and render every theme without switching
theme back                 # the theme before this one
theme reset                # back to the build's default
```

## Tuning a theme: three levels

A theme is a palette plus tweaks. Values are `#rrggbb`, `@role` (one of the palette's roles, so the tweak
still follows the theme) or `mix(a,b,t)` (t from 0 to 1, a and b any such value).

1. **A role**, and every app follows: `palette.bad = "#bf616a"`.
2. **One app**: tweak only kitty, leaving Neovim and GTK alone.
3. **One slot of one app**: kitty's `color1`, Hyprland's `active_border` (`theme slots` lists them all).

### Example: kitty's red on Nord, in Nix

In your user module (`modules/users/<you>/`), not a shared one:

```nix
theme.themes.nord.apps.kitty.color1 = "#ff5555";
theme.themes.nord.apps.kitty.cursor = "@warn";               # follows Nord's warn
theme.themes.nord.apps.kitty.color8 = "mix(@surface,@text,0.35)";
```

A name that is a preset tunes the preset; a new name makes a new theme:

```nix
theme.themes.nord-soft = { label = "Nord, soft"; extends = "nord"; palette.bad = "mix(@bad,#ffffff,0.2)"; };
```

The build renders every theme through every app, so a bad value or a broken filter fails `rebuild`, not a
switch. A tweak for a slot that doesn't exist is a warning.

To tweak apps whatever the wallpaper or accent gives, name the theme `_generated`.

### Example: the same, as your own theme (no rebuild)

```sh
theme new nord-mine --from nord        # ~/.local/share/theme/themes/nord-mine.json
theme edit nord-mine                   # opens it in $EDITOR, then validates it
theme set nord-mine
```

```json
{
  "label": "Nord (mine)",
  "extends": "nord",
  "palette": { "bad": "#bf616a" },
  "apps": {
    "kitty": { "color1": "#ff5555", "cursor": "@warn", "color8": "mix(@surface,@text,0.35)" },
    "nvim":  { "primary": "@good" }
  }
}
```

Your themes live in `~/.local/share/theme/themes/`, one file each; a file named after a shipped theme
replaces it for you, and `_generated.json` tweaks whatever the island makes from an accent or the wallpaper.
`theme list` marks yours. One limit for now: the island only takes the built-in presets, so after
`theme set <your theme>` every app follows but the island keeps its own colours (and its next change of
palette replaces yours) until it learns to take a whole palette (`docs/patches/`).
