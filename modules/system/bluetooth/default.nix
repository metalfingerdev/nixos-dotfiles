{ ... }:
{
  # Bluetooth, on at boot. The island does what Blueman did (its Bluetooth view, the pairing agent, files through obexd), so
  # Blueman is gone: two pairing agents would fight over the default. FastConnectable: known devices reconnect faster, for a
  # little more power.
  flake.modules.nixos.bluetooth = { pkgs, ... }: {
    # bt-windows-keys: on a machine that dual-boots Windows, Windows' pairings into BlueZ, so a device paired in both
    # works in both (pairing it in Windows otherwise leaves Linux's key stale: "br-connection-key-missing"). Reads
    # Windows read-only; writes only /var/lib/bluetooth/*/*/info, backed up. The island's Bluetooth view runs it
    # through pkexec. Elsewhere it finds no Windows and says so. windows_keys.py; tests: test_windows_keys.py.
    environment.systemPackages = [
      (pkgs.writeShellApplication {
        name = "bt-windows-keys";
        runtimeInputs = with pkgs; [ python3 hivex util-linux ntfs3g systemd ];
        text = ''exec python3 -I ${./windows_keys.py} "$@"'';
      })
    ];
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings.General.FastConnectable = true;
    };
  };
}