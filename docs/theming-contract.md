# The theming contract

[Docs](README.md) · [Theming](theming.md) (using it) · [ADR 0005](adr/0005-tokens-and-materials.md) (why) · [the explainer page](theming-explainer.html) (open it in a browser)

How a theme reaches every app, who owns each look setting, and the rules every repo and every theme follow.
When an app, a theme or this file disagree, this file is right and the other is a bug.

## 1. Three kinds of setting, one owner each

Every look setting of every app has exactly one owner:

| Kind | Owned by | Where it lives | Example |
|---|---|---|---|
| **Token** | the theme | `tokens` in `theme.json` | the UI font, the corner radius, the island's material |
| **App exception** | the theme, for one app | `apps.<target>.<slot>` in `theme.json` | kitty's 16 terminal colours, a border colour |
| **Repo-owned** | the app's repo | the app's own config | keybinds, kitty's tab template, window rules |

A token is set once and every app derives its own value from it: a theme names its font once, and GTK, Qt,
kitty, the island and the login screen all use it. An app exception exists only where one app needs a value no
token gives (kitty's ANSI colours) or a theme deliberately breaks from its tokens for one app.

## 2. The tokens

All under `tokens` in `theme.json`, except the palette, which stays the top-level `roles` (as it always was).

| Token | Type | Meaning |
|---|---|---|
| `roles` (top level) | colours + `dark` | the palette: `surface container high highest primary onPrimary secondary onSecondary text dim outline good warn bad`, and `dark` (bool) |
| `type.ui`, `type.mono`, `type.serif` | font family | interface, monospace and document fonts |
| `type.uiSize`, `type.monoSize`, `type.terminalSize` | number (pt) | their base sizes; apps scale from them |
| `cursor.theme`, `cursor.size` | text, number | the pointer, everywhere (desktop, login screen, X apps) |
| `icons` | text | icon theme |
| `gtk` | text | a GTK theme name, or `palette`: adw-gtk3 drawn in the theme's colours |
| `shape.radius` | number (px) | the base corner radius; `0` is square everywhere |
| `shape.roundingPower` | number | how round a corner is (2 = circle, higher = squircle) |
| `space.gapIn`, `space.gapOut`, `space.border` | number (px) | gaps between and around windows, border width |
| `shadow.range`, `shadow.power`, `shadow.alpha`, `shadow.offset` | number, number, 0–1, [x, y] | window shadow |
| `motion.curve` | [x1, y1, x2, y2] | the easing curve, for windows and the island alike |
| `motion.speed` | number (ms) | the base duration; apps scale from it |
| `motion.style` | `slide`, `fade`, `popin` | how windows appear |
| `materials.<name>` | material | named materials (below) |
| `surfaces.<surface>` | material name | which material each surface is made of (below) |
| `pictures.wallpaper`, `.lock`, `.greeter`, `.avatar` | `./file` of the theme | the pictures; `lock` and `greeter` default to `wallpaper` |
| `pictures.logo` | `./file` or `builtin:<name>` | fastfetch's logo |

Colours anywhere in a theme are `#rrggbb`, `@role` or `mix(a,b,t)`.

## 3. Materials and surfaces

A **material** is what a surface is made of:

```json
"materials": {
  "glass": { "kind": "liquid", "preset": "pomme", "tint": "@surface", "tintAlpha": 0.3, "opacity": 0.9 },
  "frost": { "kind": "blur", "blur": 0.3, "opacity": 0.92 },
  "matte": { "kind": "solid" }
}
```

| Kind | What it is | Keys |
|---|---|---|
| `solid` | opaque, matte | — |
| `translucent` | see-through, no blur | `opacity` |
| `blur` | see-through with Hyprland's blur behind | `opacity`, `blur` (0–1) |
| `liquid` | liquid glass (the hyprglass plugin) | `opacity`, `preset`, `tint`, `tintAlpha`, `blur`, and `glass`: hyprglass's own fine-tuning (`refraction_strength`, `fresnel_strength`, `specular_strength`, ...), numbers, switches or `#colours` |

A **surface** is a part of the desktop a theme assigns a material to:

| Surface | Drawn by | Kinds it can show |
|---|---|---|
| `windows`, `windowsInactive` | Hyprland (opacity per window, blur or liquid glass behind) | all |
| `island` | Quickshell (the capsule), Hyprland (blur or glass behind its layer) | all |
| `cards` | Quickshell (tiles inside the island) | `solid`, `translucent` |
| `terminal` | kitty's background opacity; its blur is the windows' | `solid`, `translucent`, `blur` |
| `lock`, `greeter` | Quickshell (the panel behind the clock and the sign-in field) | `solid`, `translucent`, `blur` |

A surface given a kind it can't show uses the next one down: `liquid` → `blur` → `translucent` → `solid`.
Hyprland's plain blur is one amount for the whole desktop: it is the `windows` material's `blur`; any other
surface with kind `blur` gets that amount. Liquid glass has its own settings for windows and for the island.

Example: a glassy theme sets `windows`, `windowsInactive`, `island` to `glass`, `cards` to `frost`; a flat one
sets `island` and `cards` to `matte`, `windows` to `frost`, `terminal` to `matte`.

## 4. Who owns what, per app

| App | Reads these tokens | App exceptions (slots) | Repo-owned |
|---|---|---|---|
| kitty | `roles`, `type.mono` + `terminalSize`, `surfaces.terminal` | the 16 ANSI colours and every UI colour | cursor shape and trail, padding, tab bar style and template, bell |
| Terminal tools (yazi, bat, btop, zsh, fastfetch's colours, the prompt) | — (kitty's ANSI colours) | — | everything; the prompt's segments |
| Hyprland | `roles` (borders), `shape`, `space`, `shadow`, `motion`, `surfaces.windows*` and `island` (the glass behind it), `cursor` | border colours | binds, window and layer rules, layout, blur fine-tuning (noise, contrast, vibrancy) |
| Island | `roles`, `type`, `shape.radius`, `motion`, `surfaces.island` + `cards`, `pictures` | — | layout, views, the icon font, fixed meanings (privacy dot colours) |
| Lock screen, login screen | `roles`, `type.ui`, `cursor`, `motion`, `surfaces.lock` + `greeter`, `pictures.lock` + `greeter` + `avatar` | — | layout, the clock face |
| GTK | `gtk`, `icons`, `cursor`, `type`, `roles` (when `gtk` is `palette`) | libadwaita's named colours | — |
| Qt (Kvantum, qt6ct) | `roles`, `type`, `icons` | Kvantum's colours | — |
| Neovim | `roles`, `shape.radius` (float borders), `surfaces.terminal` (transparency) | its colour slots | plugins, statusline layout |
| VS Code | `roles` (`dark` picks its light or dark base) | workbench colours | editor settings |
| Wallpaper | `pictures.wallpaper` | — | the transition |
| fastfetch | `pictures.logo` | — | which modules it shows |
| Boot splash, boot menu | none: in the boot image, outside the theme | — | everything (neutral) |

A change made in an app's own settings to something the theme owns goes back into the theme as a tweak,
to that setting's owner: the island's glass sliders edit the theme's materials (`tokens.materials.<name>`),
the lock's softness the lock material's `blur`, so every app using that material follows. A setting only the
island has (its corners, its text size) goes back as the island's exception (`apps.island.<slot>`).

## 5. What happens on a switch

1. `theme set <name>` (the island's picker runs the same).
2. **Load** the themes in three layers, the last winning: the themes repo's `theme.json`, `theme.themes` in
   Nix, your tweak file (`~/.local/share/theme/tweaks/<name>.json`). Your own themes sit beside them.
3. **Resolve**: follow `extends` base first; merge roles, tokens and app exceptions; resolve `@role` and
   `mix()`; check every value against its type. A bad value stops here and nothing changes.
4. **Render** every target with the resolved palette, tokens and its own exceptions into one new folder,
   `~/.local/state/theme/gen/<hash>`. A failing target stops here and nothing changes.
5. **Activate**: `current` points at the new folder (the old one becomes `previous`), copies are made where an
   app can't follow a link, and every target whose file changed reloads (`theme status` shows how each went).
6. **Apps** follow: live (kitty, Hyprland, the island, Neovim, VS Code, GTK 4 through dconf) or at their next
   start (GTK 3, Qt, fastfetch) or at the next login screen.

At login, `theme refresh` re-renders the current theme when the build changed since it was rendered, so a
rebuild never leaves the desktop on an old rendering.

## 6. How an app loads its look

Every app loads **its own base first, then the theme's file last**, so the theme wins wherever it speaks and the
base shows wherever it doesn't. The base is the **neutral stock look** (below), the same in every repo, for a
checkout used without this flake. It holds only theme-owned settings; repo-owned settings live only in the repo.

| App | Base | Theme file, loaded last |
|---|---|---|
| kitty | the kitty repo's `kitty.conf` | `include current/kitty.conf` |
| Hyprland | the hypr repo's `modules/` | `dofile ~/.local/state/theme/hyprland.lua` |
| Neovim | tokyonight | `nvim.lua`, watched |
| Island, lock | `Config.qml`'s stock palette and values | `current/*.json`, read on the engine's ping |
| Login screen | stock values in `greeter/shell.qml` | `/var/lib/greeter/*.json`, copied there on a switch |
| GTK, Qt | the system defaults (built from the default theme) | `gtk.css`, dconf, Kvantum, qt6ct files |

## 7. The neutral stock look

What every repo falls back to without a theme. Plain on purpose: a value that shows it means the theme didn't
reach that setting.

| Token | Stock value |
|---|---|
| roles (dark) | surface `#18181b`, container `#232326`, high `#2e2e32`, highest `#3a3a3f`, primary `#4a90e2`, onPrimary `#ffffff`, secondary `#2c3e55`, onSecondary `#dce6f2`, text `#e6e6e9`, dim `#a1a1aa`, outline `#5a5a60`, good `#6cc08b`, warn `#e0b050`, bad `#e5675c` |
| type | Inter 11, JetBrains Mono 10, Source Serif 4 11; terminal 14 |
| cursor, icons, gtk | Adwaita 24, Adwaita, `palette` |
| shape, space | radius 10, rounding power 2; gaps 4 / 8, border 1 |
| shadow | range 12, power 2, alpha 0.3, offset [0, 4] |
| motion | curve [0.25, 0.1, 0.25, 1], 250 ms, `slide` |
| materials | `solid` everywhere except `windows` and `windowsInactive`: `blur` 0.3, opacity 0.95 |

## 8. Light and dark

A look's other side (light or dark) is a theme of its own that `extends` the look and names it in `variantOf`.
It sets only what differs: its palette, the GTK theme and icons where the look has both, and `null` for an
exception of the look it must not inherit (`"apps": { "kitty": null }`: a dark terminal on a light side). Apps
see an ordinary theme; the island pairs them (`theme list --json` gives each its `pair`).

## 9. Rules

- **A theme is complete**: it sets every token (`tests/complete.js` in the themes repo) and holds every file it
  uses in its own folder.
- **An app reads tokens, never another app's settings.** If two apps need the same value, it is a token.
- **An app never decides a look the theme owns**: no hard-coded colour, font, radius, gap, material or duration
  outside its stock base.
- **A new app** gets a target (filter, where it reads, how it reloads), its row in §4 and §6, and stock values.
- **A new token** gets a row in §2, a stock value in §7, a value in every theme, and its readers in §4.
