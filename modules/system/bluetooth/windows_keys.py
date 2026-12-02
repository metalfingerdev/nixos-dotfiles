#!/usr/bin/env python3
"""bt-windows-keys: use Windows' Bluetooth pairings in Linux, so a device paired in both works in both.

Pairing a device in Windows gives it a new key, and the one Linux kept goes stale: BlueZ then answers
"br-connection-key-missing". This reads the keys Windows keeps (its SYSTEM registry hive, read-only) and
puts each one into BlueZ's record of the same device, for devices Linux has paired too.

Run as root (the island runs it through pkexec). It only reads Windows, mounted read-only, and writes
only /var/lib/bluetooth/<adapter>/<device>/info, each backed up first as info.before-windows.
Classic devices (headphones, speakers, most keyboards) are done; Bluetooth Low Energy ones keep their
keys differently and are listed as skipped: pair those again.

The order: pair in Linux, then in Windows, then run this once in Linux.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

BT = os.environ.get("BT_WINDOWS_KEYS_ROOT", "/var/lib/bluetooth")      # another root, for the tests


def mac(hexstr):
    """'aabbccddeeff' -> 'AA:BB:CC:DD:EE:FF'; None if it isn't 12 hex digits."""
    h = hexstr.strip().lower()
    if not re.fullmatch(r"[0-9a-f]{12}", h):
        return None
    return ":".join(h[i:i + 2] for i in range(0, 12, 2)).upper()


def parse_reg(text):
    """hivexregedit's .reg export of ...\\BTHPORT\\Parameters\\Keys -> ({adapter: {device: KEY}}, [skipped LE devices]).
    A classic pairing is a binary value named by the device's address under the adapter's key; an LE one is a
    key of its own (with LTK, IRK, ...) under the adapter."""
    text = re.sub(r"\\\r?\n\s*", "", text)                      # continued lines
    keys, skipped = {}, []
    adapter = None
    for line in text.splitlines():
        line = line.strip()
        m = re.match(r"^\[(.*)\]$", line)
        if m:
            parts = m.group(1).split("\\")
            adapter = None
            if len(parts) >= 2 and parts[-2].lower() == "keys" and mac(parts[-1]):
                adapter = mac(parts[-1])
            elif len(parts) >= 3 and parts[-3].lower() == "keys" and mac(parts[-2]) and mac(parts[-1]):
                skipped.append((mac(parts[-2]), mac(parts[-1])))          # an LE device: its own key
            continue
        m = re.match(r'^"([0-9a-fA-F]{12})"=hex(?:\(3\))?:([0-9a-fA-F,]+)$', line)
        if adapter and m:
            data = m.group(2).replace(",", "")
            if len(data) == 32:                                       # a link key is 16 bytes
                keys.setdefault(adapter, {})[mac(m.group(1))] = data.upper()
    return keys, skipped


def put_link_key(info_text, key):
    """BlueZ's info file with [LinkKey] Key= set to `key`; the rest kept as it was. None if it has no [LinkKey]
    (not a classic pairing Linux made: left alone)."""
    lines = info_text.splitlines()
    section, done = None, False
    for i, line in enumerate(lines):
        s = line.strip()
        if s.startswith("[") and s.endswith("]"):
            section = s[1:-1]
        elif section == "LinkKey" and re.match(r"^Key\s*=", s):
            lines[i] = "Key=" + key
            done = True
    return "\n".join(lines) + "\n" if done else None


def apply(keys, root=BT):
    """Each Windows key into BlueZ's record of the same device, where Linux has one. -> [(adapter, device, what)]"""
    out = []
    for adapter, devices in keys.items():
        for device, key in devices.items():
            info = os.path.join(root, adapter, device, "info")
            if not os.path.isfile(info):
                out.append((adapter, device, "not paired in Linux: skipped"))
                continue
            with open(info, encoding="utf-8") as f:
                old = f.read()
            new = put_link_key(old, key)
            if new is None:
                out.append((adapter, device, "no classic pairing in Linux: skipped"))
            elif new == old:
                out.append((adapter, device, "already the same"))
            else:
                shutil.copy2(info, info + ".before-windows")
                tmp = info + ".new"
                with open(tmp, "w", encoding="utf-8") as f:
                    f.write(new)
                os.chmod(tmp, 0o600)
                os.replace(tmp, info)
                out.append((adapter, device, "now uses Windows' key"))
    return out


def windows_partitions():
    """NTFS partitions, by lsblk."""
    out = subprocess.run(["lsblk", "-nrpo", "NAME,FSTYPE"], capture_output=True, text=True, check=True).stdout
    return [l.split()[0] for l in out.splitlines() if len(l.split()) == 2 and l.split()[1] == "ntfs"]


def read_windows():
    """The .reg export of Windows' Bluetooth keys, from the first NTFS partition that has a Windows SYSTEM hive."""
    for dev in windows_partitions():
        where = tempfile.mkdtemp(prefix="bt-windows-keys.")
        try:
            mounted = False
            for kind in (["-t", "ntfs3"], ["-t", "ntfs-3g"], []):
                if subprocess.run(["mount", *kind, "-o", "ro", dev, where], capture_output=True).returncode == 0:
                    mounted = True
                    break
            if not mounted:
                print(f"{dev}: couldn't mount it read-only (Windows' Fast Startup leaves it locked: turn that off, or shut Windows down fully)")
                continue
            try:
                hive = os.path.join(where, "Windows", "System32", "config", "SYSTEM")
                if not os.path.isfile(hive):
                    continue
                select = subprocess.run(["hivexget", hive, "\\Select", "Current"], capture_output=True, text=True).stdout.strip()
                current = "ControlSet%03d" % int(select) if select.isdigit() else "ControlSet001"
                export = subprocess.run(["hivexregedit", "--export", hive, f"\\{current}\\Services\\BTHPORT\\Parameters\\Keys"],
                                        capture_output=True, text=True)
                if export.returncode != 0:
                    print(f"{dev}: Windows has no Bluetooth pairings")
                    return ""
                print(f"Windows found on {dev}")
                return export.stdout
            finally:
                subprocess.run(["umount", where])
        finally:
            os.rmdir(where)
    print("No Windows partition with a registry found")
    return ""


def main():
    if os.geteuid() != 0:
        print("Run it as root (the island does, through pkexec).")
        return 1
    keys, skipped = parse_reg(read_windows())
    changed = apply(keys)
    for adapter, device, what in changed:
        print(f"{device}: {what}")
    for adapter, device in skipped:
        print(f"{device}: Bluetooth Low Energy, skipped: pair it again")
    if any(what == "now uses Windows' key" for _, _, what in changed):
        subprocess.run(["systemctl", "restart", "bluetooth.service"])
        print("Bluetooth restarted")
    elif not changed and not skipped:
        print("Nothing to do")
    return 0


if __name__ == "__main__":
    sys.exit(main())
