<!-- SPDX-License-Identifier: MIT
  -- Copyright (C) 2026 Jaxxen
  -->

# AGENTS.md

Notes for any agent working in this repository, assuming no prior context. Read this file and
`README.md` completely before taking any action.

---

## Installation

- In the firmware, put Secure Boot in setup mode (clear its keys), so Lanzaboote can enroll its own
  on the first boot.
- galleon has two NVMe drives, and which one is `/dev/nvme0n1` can change between boots.

---

## Host Keys

Each host decrypts its secrets with its own age key: `/persist/var/lib/sops-nix/<host>.txt` on the
host, and `secrets/<host>.yaml`, encrypted to your YubiKeys, for `install.sh`. To make one, print a
new key's recipient:

```zsh
cd ~/projects/shipyard
key=$(age-keygen -pq 2>/dev/null | grep '^AGE-SECRET-KEY')
printf '%s\n' "$key" | age-keygen -y
```

Add it to `.sops.yaml` as an anchor, with a creation rule for `secrets/<host>.yaml`, and add the
host to the rules for `fido.yaml` and `mullvad.yaml`. Then, in the same shell:

```zsh
printf '<host>: %s\n' "$key" | sops encrypt --filename-override secrets/<host>.yaml --input-type yaml --output-type yaml /dev/stdin > secrets/<host>.yaml
unset key
sops updatekeys -y secrets/fido.yaml
sops updatekeys -y secrets/mullvad.yaml
```

---

## Disks and Memory

- `disks.nix` gives each host a 4 GiB ESP, a 32 GiB swap partition encrypted with a new random key
  at every boot, so neither host hibernates, and LUKS2 (AES-256-XTS in 4 KiB sectors) holding btrfs.
- btrfs has four subvolumes: `@` (`/`), `@nix`, `@log` (`/var/log`) and `@persist` (`/persist`). All
  of them mount `noatime`, `nosuid` and `nodev`, with zstd compression, and `@log` is also `noexec`.
- Every boot deletes `@`, with `/home` and `/var` in it, and creates it again empty. If that fails,
  the boot stops instead of continuing with the old one. Anything worth keeping goes in `/persist`,
  through the persistence lists in `common.nix`.
- A bad touch while unlocking the disk asks for the key again. If the key has locked itself, take it
  out and reinsert it.
- btrfs is scrubbed every month, which finds corrupted files. There's one copy of the data, so a
  corrupted file has to come back from a backup.
- When RAM runs out, zswap compresses what has to leave it. Its pool can take up to 68% of RAM, and
  pages only go to the swap partition once it's full.

---

## Desktop

- Booting shows Plymouth, in Maple Mono, with the kernel and systemd kept quiet. The boot menu is
  hidden; hold Space while the machine starts to bring it up. Press Esc on the boot screen to see
  the text behind it.
- Plymouth, SDDM, Plasma's desktop and lock screen, and Hyprland all draw a black background, and
  Plasma shows no splash screen at login.
- SDDM offers Plasma and Hyprland. Leave the password empty, press Enter, and touch your key. Both
  sessions' lock screens unlock the same way.
- Hyprland's helpers (dunst, awww, hypridle, hyprsunset, hyprpolkitagent and darkman) only run in
  the Hyprland session, so they stay out of Plasma, which has its own. hypridle locks the session
  with waylock before sleep, and holds sleep off until it's locked.
- Each host's monitors get their mode and HDR from `jaxxen/monitors.nix`, in both sessions. Mod+P
  runs `display-mode`, which switches galleon's DP-1 or qajaq's HDMI-A-1 between 2560x1440 at 165 Hz
  without HDR, the default, and 2560x1440 at 60 Hz with it.
- KWallet, Baloo's file indexing and KDE's Get New Stuff downloads are off. The panel leaves out the
  tray's Clipboard, which is Klipper, so neither session keeps what you copy, and in both the
  clipboard empties when the app you copied from closes.
- Bluetooth is off at every boot, LE only and without audio. Mod+Alt+B runs `bt`, which turns it on
  or off and says which.
- DNS only goes to Cloudflare, over TLS and with DNSSEC, or to Mullvad's servers while it's
  connected. NetworkManager doesn't pass on the servers a network suggests, so a public Wi-Fi's
  login page may not load.
- On qajaq, save Wi-Fi networks for all users, so NetworkManager keeps them in
  `/etc/NetworkManager/system-connections`, which persists there.
- Plasma is configured with plasma-manager in `jaxxen/plasma.nix`. `~/.config` starts empty every
  boot, so a change made in System Settings lasts until the next restart unless it's added there.

---

## VM Tests

`nix flake check` and CI only prove that the hosts evaluate. Test any change to booting, the disks,
PAM or the desktop in a NixOS VM before it goes on a host.

- Write the tests in a scratch directory outside the repository, one `pkgs.testers.runNixOSTest` per
  attribute of a `tests.nix`, each with a `globalTimeout`.
- Test the real configuration, not a copy of it. Load the flake with
  `builtins.getFlake "git+file:///home/jaxxen/projects/shipyard"`, which only sees new files once
  they're staged, and read scripts and units from `nixosConfigurations.<host>.config`.
- To run a whole host, import the modules that `host` lists in `flake.nix`, except
  `hardware-configuration.nix`. Turn off Lanzaboote, nixos-eac and the rollback, make `/persist` a
  tmpfs, and replace the secrets with dummies encrypted to a throwaway age key. The real keys and
  secrets never go into a VM.
- To test the initrd, put the root on a disk from `virtualisation.emptyDiskImages`, through
  `virtualisation.fileSystems`. `machine.crash()` is a power cut. The initrd only has the programs
  it's given, and a test VM panics where a host would enter emergency mode, unless the initrd's
  `panic-on-fail` service is off.
- QEMU's `u2f-emulated` key, in `qemu_test` built with `u2fEmuSupport`, works for every PAM login.
  It can't unlock LUKS, so stand in for that with a key file, and for a bad touch with a wrapper
  that fails before it runs the real unlock.
- Build each test's `.driver` first, which checks its script without starting a VM. Until the VM has
  booted, wait with Python's `time.sleep()`, since `machine.sleep()` needs a booted VM. Format a
  test LUKS disk before the boot unlocks it, because systemd ignores an unlocked disk that's blank.
- Reproduce the problem with the current configuration first, so the test is known to catch it.
  Then test the change, along with a normal boot, a reboot and a clean shutdown.
- Only run graphical programs in a VM, never on the display in use. `machine.screenshot("name")`
  saves a picture in the test's output, which needs `--out-link result` in place of `--no-link`.

Run independent tests together, in the background, with as many jobs as there's free memory for:

```zsh
nix build --impure --no-link -L --keep-going -j 4 --expr 'builtins.attrValues (import ./tests.nix)' > test.log 2>&1
```
