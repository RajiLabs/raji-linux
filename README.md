# Raji Linux OS 0.2.1

A security-first, Windows-friendly desktop built on Bazzite.
Independent project; not affiliated with or endorsed by Bazzite or Universal Blue.
Linux® is the registered trademark of Linus Torvalds in the U.S. and other countries.
The Raji Labs name, logo and artwork are not open source. See NOTICE.

## Build
1. Run `setup.ps1` once on Windows. It creates the signing key, the repo, and starts the build.
2. When "Build container image" is green, open the `raji-linux` package on GitHub, then Package settings, and set visibility to Public. Installed PCs need this to receive updates.
3. Test in a virtual machine first: install stock Bazzite KDE in the VM, then run
   `sudo bootc switch ghcr.io/rajilabs/raji-linux:latest` and restart.
   Check that it starts, `raji check` runs, and `raji undo` goes back.
4. Installer: Actions > "Build installer" > Run workflow. Test it in a VM before any real PC:
   `test-vm.ps1 -Installer PATH-TO-ISO`

Back up the signing key folder offline. If it is lost, installed PCs will reject future updates.

## New in 0.2
- Raji Linux OS wallpaper, icon and welcome banner
- Raji Security: a toggle for each protection. On by default: firewall, encrypted DNS, hardening, download virus scan, daily check. Off by default: ad blocking, USB blocking, webcam blocking
- Raji Tools: optional office, bookkeeping, PDF, backup and remote desktop apps; repair tools testdisk, ddrescue, nmap and smartmontools
- Raji AI: private assistant, on this PC only. The 2.5 GB model downloads only when asked for
- Raji Passwords: opens Bitwarden's download page

Virus scanning skips parts of files over 500 MB. Quarantine folder: ~/.local/share/raji/quarantine

## What 0.1 changed
- Raji Linux OS name and `raji` default hostname
- Updates accepted only when signed with the Raji Labs key
- Inbound connections blocked by default; SSH off
- Kernel hardening that leaves Steam and Flatpak sandboxes working
- Encrypted DNS when the network supports it
- PowerShell 7, so Raji Labs scripts run on the same engine as on Windows
- `raji check`, `raji drives`, `raji update`, `raji undo`

Steam Remote Play, KDE Connect and local game hosting may need a firewall exception.

`UPSTREAM-README.md` is the original template's documentation.

Sentinel and other confidential Raji Labs code must never be added here: this repo is public.
