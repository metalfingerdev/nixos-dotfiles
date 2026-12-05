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

**State**:
What an app writes for itself at run time (the island's settings, calendars); never part of a **Feature**'s config.
_Avoid_: config, dotfiles
