# Theme specs and generations

Who decides the theme, and where the island's look, pictures and wallpaper live: superseded by [ADR 0004](0004-the-engine-decides.md).

[ADR 0002](0002-theming.md) made every app's colours come from one palette, rendered at run time by the same jq filters the build uses. Three things were missing: a theme could not be fine-tuned for one app without changing that app for every theme; the engine never knew which theme was active, because the island sent bare roles (no name, no label), so a per-theme tweak could only be matched at build time; and applying a theme replaced each file atomically but not the set, so a failure midway left apps on different themes.

A **Theme** is now a spec: a **Palette** plus role overrides plus **Tweaks** (one value for one **Slot** of one **Theme target**), optionally extending another theme. Three levels of tuning follow: change a role and every app follows; tweak one app; tweak one slot. A tweak's value is `#rrggbb`, `@role` (so it still follows the theme) or `mix(a,b,t)`, and nothing else.

The work is split into **Producers** (the island, `theme set`, a user's file: they decide), one **Engine** (`theme-engine`: resolve and render, the only place either happens, run by the build's validation and the `theme` command alike) and **Consumers** (the targets: a filter, where the app reads its file, how it reloads). Producers send palette contract v1: the 14 roles and `dark`, with optional `name` and `source` (`preset`, `accent`, `wallpaper`, `custom`); anything else is dropped before a filter sees it. A named theme takes the producer's roles as its base when it sent any (the island may have raised contrast), then its own role overrides: a theme that overrides a role the island adjusted for contrast loses that adjustment for that role. An unnamed palette (accent, wallpaper) takes the tweaks of a theme called `_generated`, if there is one.

Activation becomes a **Generation**: every target rendered into one immutable folder under `~/.local/state/theme/gen/`, named by a hash of the resolved spec and the engine's target list; `current` and `previous` are symlinks swapped atomically, so a failed render changes nothing and `theme back` is a swap. Rendering stays at run time through the same filters: symlinks only activate what was rendered, which is why this is not 0002's rejected "pre-render everything and switch by symlink".

## Considered Options

- Tweaks in Nix only, with no run-time knowledge of the theme: the island's live switches would drop them. Rejected.
- Per-theme conditionals inside filters, keyed on `label`: the island sends no label, and every filter grows a branch per theme. Rejected.
- Pre-render every theme and switch by symlink (0002's rejected option): still cannot reach generated palettes. Rejected again; generations render on demand.
- A state file per app written in place (0002 as built): no set-level atomicity, no undo. Replaced.

## Consequences

- Filters take `$tweaks` (always passed, `{}` when none) and read every setting through `c::slot`; with no tweaks their output is byte-identical to before (`tests/theme/regress.sh`).
- Every target declares its `slots`; a tweak for an undeclared one is a warning at evaluation and at switch, not a failure.
- A generation is named by the first 16 hex digits of a SHA-256 over the resolved spec (keys sorted) and the target list (each filter's store path, so a changed filter is a new generation); re-applying a theme reuses its folder. `theme gc`, run after every switch, keeps `current`, `previous` and the `theme.keep` (default 5) most recently used others.
- Targets reach their app by `mode`. `link`: kitty includes `current/kitty.conf` itself; Hyprland and GTK read a path tmpfiles links into `current` (`L+`), and tmpfiles seed `current` with the build's default only when it is missing, so a fresh home is themed and nothing dangles. `copy`, on every switch: nvim (the nvim repo's watcher reacts to `nvim.lua` itself changing, not to `current` being swapped), VS Code (`_watch` watches the file, not what a link points at), Kvantum (not verified to follow a link), and the greeter (another user, who can't read the home folder).
- Slots are typed (colour, number, text), so a theme sets the whole look, not only colours: the island's shape, glass and fonts, the desktop's GTK theme, icons, cursor and fonts (dconf, live), Hyprland's geometry, kitty's font, the wallpaper. Targets with a full look write every key with today's values as defaults, so switching never leaves the last theme's values behind; the wallpaper is set only when the theme changes.
- `resolve.jq` is a jq program, not a module: jq 1.8 fails to compile it (an assertion in compile.c) when imported from another file.
- User themes live in `~/.local/share/theme/themes/` (the person's data; ADR 0001 keeps `~/.config` ours-free).
- The island can only take preset names over IPC: `theme set` of any other theme renders it without the island, whose own colours then stay as they were, until the island gains a palette IPC ([spec](../patches/quickshell-island-palette-ipc.md)); the island names the theme it hands over once [quickshell-theme-identity.patch](../patches/quickshell-theme-identity.patch) is applied there.
