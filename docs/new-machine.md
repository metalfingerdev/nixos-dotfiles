# A new machine

[Docs](README.md)

`modules/hosts/example/` is a template: a desktop with the terminal, development and apps bundles, and
nothing personal (no `agent` or `ai` bundle, no Secure Boot). Dual-booting Windows? Read
[Dual-booting](dual-boot.md) first. Reinstalling omen itself is in [Everyday use](everyday.md#reinstalling-omen).

1. You. Copy the template user and set `user` to the account the installer made (a different name is
   a new account with no password). Uncomment your git identity in it.

   ```sh
   cp -r modules/users/changeme modules/users/alice
   ```

2. The machine. Copy the host, name it, and write its hardware file:

   ```sh
   cp -r modules/hosts/example modules/hosts/laptop2
   cd modules/hosts/laptop2 && mv example.nix laptop2.nix && sed -i 's/example/laptop2/g' default.nix laptop2.nix
   nixos-generate-config --show-hardware-config > _hardware.nix
   ```

   `_hardware.nix` starts with `_`, so import-tree skips it and `laptop2.nix` imports it.
3. Pick. In `default.nix`, replace `changeme` with `alice` and add a driver for your GPU (copy the nearest
   one in `modules/drivers`, name it after your card). In `laptop2.nix`, set `time.timeZone`. Add or remove bundles in the list as you like.
4. Track the files. A flake can't see untracked files, and there's no host list to edit:

   ```sh
   git add modules/users/alice modules/hosts/laptop2
   ```

5. Build, then switch.

   ```sh
   nixos-rebuild build --flake .#laptop2
   sudo nixos-rebuild boot --flake .#laptop2 --option experimental-features 'nix-command flakes'
   ```

   The `--option` is only needed once: after this build `core` turns flakes on for good.

Everything in `system/`, `bundles/` and `features/` is shared, so every host picks from the same names.
A machine's own values (time zone, boot limits, GPU bus IDs) stay in its host folder, and its screens in
the hypr repo (`hosts/<hostname>.lua`, [Dotfiles](dotfiles.md)).

The `agent` bundle (local models) and the `ai` bundle (Claude Code, Antigravity) are personal: add them
to the host's list like omen does. Nothing touches `~/.ssh` for you: GitHub over SSH is in my own user
module (`users/admin`), so copy those lines if you want it.

## Ollama on a new machine

The `agent` bundle only turns Ollama on, and it runs on the CPU. Which GPU build, which models and how big
a window are the machine's own, so they go in its host folder. With an NVIDIA card:

1. Copy `modules/hosts/omen/ollama.nix` to `modules/hosts/laptop2/ollama.nix` and change
   `flake.modules.nixos.omen` to `flake.modules.nixos.laptop2`.
2. Size `loadModels` and `OLLAMA_CONTEXT_LENGTH` to the card's VRAM.
3. Give the first build the CUDA cache, or it compiles Ollama (hours, and tens of GB of disk):

   ```sh
   nixos-rebuild build --flake .#laptop2 \
     --option extra-substituters https://cache.nixos-cuda.org \
     --option extra-trusted-public-keys cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=
   ```

The file already lists the cache, but a rebuild only uses the caches the running system knows, so the
flags are needed once. After the first switch they aren't. No NVIDIA card: skip `ollama.nix`.

Next: [Dual-booting](dual-boot.md)
