{ ... }:
{
  # No swapfile, so no hibernation: the lid just suspends (logind's default) and systemd refuses
  # hibernate outright. zram stays as the only swap, in RAM. Merged into the `omen` module.
  flake.modules.nixos.omen.systemd.sleep.settings.Sleep = {
    AllowHibernation = "no";
    AllowSuspendThenHibernate = "no";
    AllowHybridSleep = "no";
  };
}
