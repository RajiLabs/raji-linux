# Raji Linux 0.1

A security-first, Windows-friendly desktop built on Bazzite.
Independent project; not affiliated with or endorsed by Bazzite or Universal Blue.

## Build
1. Run `setup.ps1` once on Windows. It creates the signing key, the repo, and starts the build.
2. When "Build container image" is green, open the `raji-linux` package on GitHub, then Package settings, and set visibility to Public. Installed PCs need this to receive updates.
3. Test in a virtual machine first: install stock Bazzite KDE in the VM, then run
   `sudo bootc switch ghcr.io/rajilabs/raji-linux:latest` and restart.
   Check that it starts, `raji check` runs, and `raji undo` goes back.
4. Only after the VM passes: Actions > "Build disk images" > amd64 makes an installer ISO.

Back up the signing key folder offline. If it is lost, installed PCs will reject future updates.

## What 0.1 changes
- Raji Linux name and `raji` default hostname
- Updates accepted only when signed with the Raji Labs key
- Inbound connections blocked by default; SSH off
- Kernel hardening that leaves Steam and Flatpak sandboxes working
- Encrypted DNS when the network supports it
- PowerShell 7, so Raji Labs scripts run on the same engine as on Windows
- `raji check`, `raji drives`, `raji update`, `raji undo`

Steam Remote Play, KDE Connect and local game hosting may need a firewall exception.

`UPSTREAM-README.md` is the original template's documentation.

Sentinel and other confidential Raji Labs code must never be added here: this repo is public.
