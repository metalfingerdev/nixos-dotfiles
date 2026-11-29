{ ... }:
{
  # Closing the lid suspends; after an hour asleep it wakes and hibernates, so a forgotten laptop doesn't
  # drain its battery. Hibernating needs swap big enough for the image, which the host provides; without
  # it logind just suspends.
  flake.modules.nixos.lid-sleep = {
    services.logind.settings.Login.HandleLidSwitch = "suspend-then-hibernate";
    systemd.sleep.settings.Sleep.HibernateDelaySec = "1h";
  };
}
