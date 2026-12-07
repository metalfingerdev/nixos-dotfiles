# What's installed

[Docs](README.md)

Everything `omen` gets, grouped the way `modules/hosts/omen/default.nix` pulls it in. How the groups fit
together is in [Repo layout](layout.md#from-host-to-feature). The template host, `hosts/example`, gets
`desktop`, `terminal`, `development` and `apps` from the same lists, and none of omen's own parts.

## The other hosts

`home` (`modules/hosts/home/`) is a gaming-only machine, built with `#home`. It gets `admin`, `desktop`,
`terminal` and the `gaming` bundle (Steam), but no dev tools or apps. It leaves out `secure-boot`, so it
boots plain systemd-boot until it has keys. Its `_hardware.nix` is a placeholder: replace it with
`nixos-generate-config --show-hardware-config` before installing ([A new machine](new-machine.md)), and add
a driver for its card ([Drivers](#drivers)).

`vm` is a VMware guest for trying the desktop. It uses `vmware` (guest tools and the software-GL
workarounds), `zram` (no swapfile), and none of omen's own parts.

## omen

`modules/hosts/omen/omen.nix`, with its own `_hardware.nix` beside it: hostname `omen`, `stateVersion`
26.05, time zone `Asia/Kolkata`, and `hp_bioscfg` blacklisted to silence an HP BIOS warning. Files beside
it are only for this machine: `radeon.nix` keeps Electron apps on the Radeon so the GeForce can
power down, `ollama.nix` picks its CUDA build of Ollama (from the NixOS CUDA cache) and its model, `sleep.nix` turns hibernation off. Its list also adds `admin` and the `agent`,
`ai`, `media` and `editing` bundles.

Hybrid graphics: the desktop runs on the Radeon iGPU, and the GeForce stays powered off until you start an
app on it with `nvidia-offload <app>`.

## users

`modules/users/`, one person each. A host lists the ones who use it.

| Module | What it sets |
|--------|--------------|
| `admin` | My account (groups `wheel`, `networkmanager`), git name and email, GitHub over SSH (`users/admin/ssh.nix`), and my Firefox start page (`users/admin/`) |
| `changeme` | The template, for whoever copies it; a build warns while it is still `changeme` |

## secure-boot

`modules/system/secure-boot/`: Secure Boot through lanzaboote in place of systemd-boot, with keys in
`/var/lib/sbctl` and `sbctl` to manage and check them ([details](secure-boot.md)). The boot menu keeps the
10 newest generations, but on omen only the newest plus the running one: its 196 MB EFI partition is shared
with Windows 11.

## Drivers

`modules/drivers/`, one per card, named after it. omen imports both of its own; copy the nearest one for
another card.

| Module | What it sets |
|--------|--------------|
| `radeon-vega-cezanne` | Mesa; the kernel's amdgpu driver needs nothing more |
| `geforce-gtx-1650-mobile` | NVIDIA's driver in place of nouveau, with its open kernel module (set `hardware.nvidia.open = false` in the host for cards older than Turing) and video memory kept across suspend |
| `amd2nvidia-gpu-offload` | Offload from the iGPU to the dGPU: the GeForce stays off until `nvidia-offload` (bus IDs are in the host) |
| `vmware` | VMware guest tools, and the workarounds that let Hyprland run on its virtual GPU |

## desktop

`modules/system/desktop/`: `core` plus everything below.

### core

`modules/system/core/`, plus `vim`, `wget` and `git`.

| Module | File | What it sets |
|--------|------|--------------|
| `bootloader` | `core/bootloader.nix` | systemd-boot with the 10 newest generations in its menu, unless the host adds [`secure-boot`](#secure-boot) |
| `nix` | `core/nix.nix` | Allows unfree packages, turns on flakes and the `nix` command |
| `etc-nixos` | `core/etc-nixos.nix` | `/etc/nixos` as a read-only copy of the flake the running system was built from |
| `nix-ld` | `system/nix-ld/` | Lets downloaded Linux binaries run, with `libstdc++`, OpenSSL, curl and ICU available to them |

### The rest of the desktop

| Module | Folder | What it sets |
|--------|--------|--------------|
| `session` | `system/session/` | The ly login screen, GNOME Keyring (unlocked at login), polkit, touchpad support (libinput), printing (CUPS) |
| `greeter` | `features/greeter/` | The island's own login screen in place of ly. Remove it from the host's list to go back |
| `hyprland` | `features/hyprland/` | Hyprland with XWayland, started through UWSM, bringing in `awww`, `quickshell` and the programs its binds start; links the [hypr repo](dotfiles.md) to `/etc/xdg/hypr` (plugins named by `HYPR_PLUGIN_DIR`); builds the `hypr-window-rotate` plugin (with a patch so rotated picture-in-picture video isn't cut off) and the `hyprglass` liquid glass plugin (the flake input is pinned to a release tag), each left out with a warning when nixpkgs' Hyprland isn't the one it was written for |
| `awww` | `features/awww/` | The `awww` wallpaper daemon, as a systemd user service |
| `quickshell` | `features/quickshell/` | (the programs it calls are listed in the quickshell repo's own `flake.nix`) Quickshell as a systemd user service that restarts on a crash, the island config from the [quickshell repo](dotfiles.md), `hyprsunset` (night light), `wf-recorder` (screen recording), the clipboard history, the colour picker and `calendar` |
| `audio` | `system/audio/` | PipeWire with PulseAudio and ALSA compatibility (incl. 32-bit) and WirePlumber, rtkit; `pavucontrol` and `pulsemixer` |
| `network` | `system/network/` | NetworkManager and the firewall |
| `bluetooth` | `system/bluetooth/` | Bluetooth on at boot, Blueman and fast connect. omen's Realtek autosuspend fix is in `omen.nix`, not here |
| `power` | `system/power/` | power-profiles-daemon (performance / balanced / power-saver) |
| `usb` | `system/usb/` | udisks2 and gvfs for mounting, `udiskie` automounting USB drives (a user service, no tray icon), `libmtp` for phones |

How the desktop pieces work together: [The desktop](desktop.md).

### theme

`modules/system/theme/`: the theme engine and the looks; every app's look follows the theme ([the contract](theming-contract.md))
([ADR 0002](adr/0002-theming.md)).

| Module | File | What it sets |
|--------|------|--------------|
| `theming` | `theming.nix` | The theme engine ([Theming](theming.md)): `theme.palette` (the default theme; `looks.nix` makes it `mocha`), the themes from the `themes` repo, `theme.themes` (themes tuned, or new ones: a palette plus per-app tweaks), the targets features declare with their slots, every theme rendered through every target at build time, `theme.boot.splash` (`splash.nix`), and the `theme` command: `set`, `apply`, `back`, `reset`, `tweak`, `export`, `status`, `show`, `slots`, `validate`, `list [--json]`, `new`, `edit`, `get`, `gc`. Your own themes are files in `~/.local/share/theme/themes/`, your tweaks in `~/.local/share/theme/tweaks/`. The island picks through it and shows what it applied |
| `cursor` | `cursor.nix` | The macOS cursor, 24 px, for GTK, X11 apps and Hyprland (hyprcursor) |
| `gtk` | `gtk.nix` | GTK 3 through adw-gtk3 and GTK 4/libadwaita in the theme's colours (`gtk.css` targets, dark/light live), the Adwaita icon theme |
| `qt` | `qt.nix` | Qt through qt6ct and the Kvantum theme "Island" in the theme's colours |
| `fonts` | `fonts.nix` | JetBrains Mono, Inter and Material Symbols, with fontconfig |

Themed apps: kitty (its 16 colours carry fastfetch, bat, zsh, btop's TTY theme and the prompt), Hyprland's
borders, Neovim (tokyonight recoloured), GTK, Qt, VS Code (the "Island" theme: pick it once), the island
and the login screen. kitty, Hyprland, Neovim, VS Code and the island change at once; GTK and Qt apps at their next start.

## terminal

`modules/bundles/terminal/`

| Module | What it sets |
|--------|--------------|
| `kitty` | The kitty terminal, wrapped with the kitty repo's config |
| `shell` | zsh (everyone's shell) with aliases: `rebuild`, `boot`, `build`, `try`, `clean` (see [Everyday use](everyday.md)), `v`, `lg`, `nsh`, `cat` as bat, `ls` as lsd, and `btw`, a canary that only exists if this shell config applied; autosuggestions, highlighting, carapace completions, the oh-my-posh prompt (catppuccin_mocha) and nix-your-shell. They leave out `#omen`, so they build whichever host they run on. Also direnv with nix-direnv, fzf (Ctrl-R), zoxide (`z`), bat, ripgrep, fd, tree, sqlite, uv and shellcheck; history ignores duplicates and lines starting with a space |
| `yazi` | The yazi file manager, opening text in Neovim, config from the yazi repo |
| `fastfetch` | fastfetch wrapped with its config; its logo is the theme's (`pictures.logo`), the Marin GIF in `assets/fastfetch` without one |
| `utils` | `brightnessctl`, `playerctl` (media keys), `libnotify` (`notify-send`), `grimblast` (screenshots), `usbutils`, Thunar, `p7zip`, `btop`, `file`, `jq`, `xclip` |

## development

`modules/bundles/development/`

| Module | What it sets |
|--------|--------------|
| `git` | git's shared config and `gh`; git itself comes from `core`. Who you are, and my HTTPS-to-SSH rewrite for GitHub, are in each person's module (`modules/users/`) |
| `lazygit` | lazygit |
| `neovim` | Neovim wrapped with the nvim repo's config, plus `ripgrep`, `nil` (Nix language server), `nixpkgs-fmt`, Node and gcc for plugins (that list is the nvim repo's own `flake.nix`) |
| `vscode` | VS Code (FHS build, so marketplace extensions with binaries work), keeping sign-ins in GNOME Keyring, with direnv, `nil` and `nixpkgs-fmt`. Settings and extensions come from Settings Sync ([Dotfiles](dotfiles.md#vs-code)) |
| `python3` | Python 3 with pandas and numpy |
| `webdev` | Node, pnpm, Bun, TypeScript and its language server, HTML/CSS/JSON/ESLint servers, Svelte language server, Prettier; global installs go to `~/.local/share/pnpm` and `~/.npm-global` (both on `PATH`) |

## apps

`modules/bundles/apps/`

| Module | What it sets |
|--------|--------------|
| `firefox` | Firefox, as the default browser. my Marin start page is `users/admin/firefox-start-page.nix` |
| `vlc` | VLC |
| `qimgv` | An image viewer |
| `zathura` | A PDF viewer |

## media

`modules/bundles/media/`: separate from `apps` because qBittorrent opens a firewall port.

| Module | What it sets |
|--------|--------------|
| `stremio` | The Stremio streaming server as a user service, started by hand: `systemctl --user start stremio-service` |
| `bittorrent` | qBittorrent, its listening port 51413 opened in the firewall (TCP and UDP); set qBittorrent to that port once (Connection) |

## editing

`modules/bundles/editing/`: large, so a host picks it only if it wants it.

| Module | What it sets |
|--------|--------------|
| `audacity` | Audacity, for recording and editing audio |
| `kdenlive` | Kdenlive, for editing video |
| `handbrake` | HandBrake, for converting video |
| `gimp` | GIMP |
| `libreoffice` | LibreOffice |
| `calibre` | Calibre, for converting e-books and sending them to a Kindle |

## omen's own

Personal, so not in any shared bundle; omen lists them itself.

| Module | What it sets |
|--------|--------------|
| `agent` | The local LLM bundle: Ollama (localhost; the host chooses its models, window and GPU build), SearXNG, Crush, and `nilo-agent` (the island's agent). See [Agents](agents.md) |
| `ai` | Cloud coding agents: `claude-code` (the CLI) and `antigravity` (Google's editor and its CLI). See [Agents](agents.md) |

## Not used on omen

| Module | Where | What it would add | To turn it on |
|--------|-------|-------------------|---------------|
| `gaming` | `bundles/gaming/` | The `steam` feature: Steam with its 32-bit graphics and runtime. `home` already uses it | Add `gaming` to omen's list |
| `luarocks` | `features/luarocks/` | Lua 5.4 with luarocks, gcc, make and pkg-config, with `~/.luarocks` on the Lua and shell paths | Add it to `development` |
| `sshd` | `system/sshd/` | The OpenSSH server, key-only: no passwords, no root login, only real users, 3 tries, and escalating bans (up to a day) for failed or crashing clients | Add it to the host's list |
| `auto-upgrade` | `system/auto-upgrade/` | Every night at 04:00, build the latest push of the repo the host names in `system.autoUpgrade.flake` for the machine's hostname and make it the default for the next boot. It only installs what you've pushed, never newer packages | Add it to the host's list |

Next: [The desktop](desktop.md)
