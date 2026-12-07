# Tokens and materials; every repo rebuilt to one contract

The theme engine ([ADR 0002](0002-theming.md)–[0004](0004-the-engine-decides.md)) was grafted onto a desktop
that began as a hard-coded "Marin" rice. Every app repo kept its Marin look and the theme overrode it piecemeal:
some settings had two owners (the island wrote Hyprland's window blur and opacity, the theme its borders), some
none (Hyprland's animations, the login screen's font and glass, the island's spacing), and values several apps
share were set per app (a theme named its font in three places) and reached the login screen and Hyprland
through workarounds (a copied desktop.json, Lua parsing it). A rebuild also left the active rendering stale
until `theme set` ran again.

We write one contract ([docs/theming-contract.md](../theming-contract.md)) and rebuild the engine and every
repo to it:

- **Tokens**: a theme sets shared values once (`tokens`: type, cursor, icons, GTK theme, shape, space, shadow,
  motion, pictures), beside its palette (`roles`). Every target's filter receives them. Per-app `apps.<x>`
  stays for exceptions only.
- **Materials**, after Apple's materials but freer: a theme names materials (`solid`, `translucent`, `blur`,
  `liquid`) and assigns one to each surface (windows, inactive windows, island, its cards, terminal, lock,
  login). A glassy theme and a flat matte one are two assignments, not two code paths. A surface degrades a
  kind it can't show (`liquid` → `blur` → `translucent` → `solid`).
- **One owner per setting**: token, app exception or repo-owned; the contract lists each app's.
- **Repos keep a neutral stock base** (the same plain look in each, under the theme), so a standalone checkout
  works and a value the theme failed to reach is visible.
- **`theme refresh`** at login re-renders when the build changed.

Rebuilt in this order: contract, engine and themes, kitty and Neovim, Hyprland, login and lock screens, the
island; deeper redesigns of Hyprland, the island, kitty and the lock screen follow on top.

## Considered Options

- Repos with no look at all, a bundled fallback theme file instead: rejected by the person; each repo keeps a
  base look, neutral, so no theme is copied into four repos.
- Per-app settings only (as before): a shared value set in many places drifts. Rejected for tokens.
- The repos' base being the default theme (Mocha): its values would live in every repo too. Rejected for a
  neutral stock look.

## Consequences

- `theme.json` gains `tokens`; `tests/complete.js` requires every one; the five looks move their look there.
- Filters read `$tokens`; the copied desktop.json for the login screen and Hyprland's Lua reading it go.
- The island stops writing Hyprland's window blur and opacity: the windows' material is the theme's.
- Hyprland's plain blur is one amount for the desktop (the windows' material's); liquid glass keeps separate
  windows and island settings.
- The boot splash and boot menu stay outside the theme (the boot image can't follow a switch).
