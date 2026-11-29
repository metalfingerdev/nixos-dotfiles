{ ... }:
{
  # A swapfile on disk to hibernate into (`systemctl hibernate`). No resume= or resume_offset needed:
  # systemd stores the file's location in an EFI variable at hibernate time and the initrd reads it.
  # 8 GiB, not RAM-sized, because omen's / is small; the image is compressed, and systemd refuses to
  # hibernate (it doesn't fail half-way) if more is in use than the file can hold. Without it there's
  # nothing to hibernate into, and the island hides Hibernate. Merged into the `omen` module.
  flake.modules.nixos.omen.swapDevices = [ { device = "/var/lib/swapfile"; size = 8 * 1024; } ];
}
