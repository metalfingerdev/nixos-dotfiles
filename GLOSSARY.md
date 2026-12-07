# nixos-dotfiles

One flake that builds whole machines: what each one runs, how it looks, and who uses it.

## Language

**Feature**:
One app or tool, carried with its own config so it can't run without it, and switched on by name.
_Avoid_: module (alone), program, package

**Bundle**:
A named group of **Features** a **Host** picks together.
_Avoid_: profile, preset

**Host**:
One machine: the **Bundles** and **Features** it picks and the values true only of it.
_Avoid_: system, config

**Person**:
One account on a **Host**, with what is truly theirs: login, identity, keys and the **Checkout**.
_Avoid_: user module, profile

**Config repo**:
A separate repository holding one **Feature**'s config (hypr, nvim, quickshell, kitty, yazi), pulled in by the flake.
_Avoid_: dotfiles, submodule

**Checkout**:
Where a **Person** keeps this flake on disk, which rebuilds and live-edited settings point at.
_Avoid_: flake path, repo dir

**Look**:
A **Feature**'s appearance (logo, prompt theme), shipped with it as the default rather than set per **Person**.
_Avoid_: rice, theme (alone)

**Palette**:
A set of named colour roles (surface, primary, text, bad...) and whether it is dark; the presets have names, the island also makes them from an accent or the wallpaper.
_Avoid_: colour scheme, theme (alone)

**Role**:
A named colour of a **Palette** (surface, primary, bad...), which every **Theme target** draws from.
_Avoid_: colour variable, token

**Theme**:
A **Palette** plus role overrides and **Tweaks**, optionally extending another theme; the presets are themes too.
_Avoid_: scheme, rice, skin

**Slot**:
A named setting of one **Theme target** that a **Theme** may override (kitty's color1, Hyprland's active_border).
_Avoid_: key, variable, option

**Tweak**:
One value for one **Slot** of one **Theme target**, within one **Theme**; a person's own, made in the island or with `theme tweak`, are laid over the theme (ADR 0004).
_Avoid_: override (alone), patch

**Producer**:
Whatever asks the engine for a **Theme** or a **Tweak** (the island's picker, `theme set`, a person's file); the engine decides.
_Avoid_: source, client

**Consumer**:
A **Theme target** seen from the engine: what it renders, where the app reads it, how it reloads.
_Avoid_: plugin, hook

**Generation**:
One complete, immutable rendering of every **Theme target** for one resolved **Theme**; switching activates one.
_Avoid_: snapshot, build, version

**Token**:
A value a **Theme** sets once for every app that needs it (a font, the cursor, the corner radius, a **Material**); `tokens` in theme.json (docs/theming-contract.md).
_Avoid_: variable, global setting

**Material**:
What a **Surface** is made of: `solid`, `translucent`, `blur` or `liquid` (glass), with its opacity, blur and tint; named in a **Theme**.
_Avoid_: effect, style

**Surface**:
A part of the desktop a **Theme** assigns a **Material** to: windows, inactive windows, the island, its cards, the terminal, the lock and login screens.
_Avoid_: layer (Hyprland's word for something else), panel

**Theme target**:
A **Feature**'s share of the theme: how a **Palette** becomes the colour file its app reads, where the app reads it, and how a running app takes a new one.
_Avoid_: template, theme hook

**State**:
What an app writes for itself at run time (the island's settings, calendars); never part of a **Feature**'s config.
_Avoid_: config, dotfiles
