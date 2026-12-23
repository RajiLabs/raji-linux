#!/bin/bash
# Turns a pinned copy of Bazzite's live installer (Apache-2.0) into the Raji Linux OS installer.
# Usage: brand.sh PATH-TO-BAZZITE/installer     Stops at the first thing that is not as expected.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "$1"
hook=titanoboa_hook_postrootfs.sh
gui=system_files/shared/usr/bin/on_gui_login.sh
hicolor=system_files/overrides/usr/share/icons/hicolor

need() { grep -qF -- "$2" "$1" || { echo "Expected text not found in $1: $2" >&2; exit 1; }; }
swap() { need "$1" "$2"; F="$2" T="$3" perl -pi -e 's/\Q$ENV{F}\E/$ENV{T}/g' "$1"; }

# Install our system, not Bazzite: these lines look the system up by its name
swap "$hook" "'bazzite*'" "'raji-linux*'"
swap titanoboa_hook_preinitramfs.sh "'bazzite*'" "'raji-linux*'"
swap "$gui" "'bazzite*'" "'raji-linux*'"
swap system_files/overrides/usr/libexec/ublue-motd "'bazzite*'" "'raji-linux*'"
swap system_files/shared/usr/share/conky/conky.conf "'bazzite*'" "'raji-linux*'"
swap system_files/shared/usr/share/conky/conky.conf '"*bazzite*"' '"*raji-linux*"'
# Stop instead of building an installer with nothing to install
# shellcheck disable=SC2016
swap "$hook" 'sbkey=' '[[ "$imageref" == */raji-linux && -n "$imagetag" ]] || { echo "Raji Linux OS image not found" >&2; exit 1; }
sbkey='

# The Secure Boot key must be the one we checked
# shellcheck disable=SC2016
swap "$hook" 'curl -Lo /usr/share/ublue-os/sb_pubkey.der "$sbkey"' 'curl -fLo /usr/share/ublue-os/sb_pubkey.der "$sbkey"
echo "4e5c68474cb133fd8984d9599762cece9100c3e6cd8a9709aeaabd85dd9e70d1  /usr/share/ublue-os/sb_pubkey.der" | sha256sum --check'

# Names people see
swap "$hook" 'echo "Bazzite release' 'echo "Raji Linux OS release'
swap iso.yaml 'Bazzite-Live' 'Raji-Live'
swap iso.yaml 'Launch Bazzite Installer' 'Install Raji Linux OS'
for f in "$gui" system_files/shared/usr/bin/bootloader_restore \
    system_files/shared/usr/share/applications/bazzite_bootloader_restoring_tool.desktop \
    system_files/overrides/usr/share/ublue-os/motd/bazzite.md \
    system_files/overrides/usr/share/ublue-os/motd/bazzite.sv.md; do
    swap "$f" 'Bazzite' 'Raji Linux OS'
done
# Our users ask us for help, not Bazzite
swap "$gui" 'https://discord.bazzite.gg' 'https://github.com/RajiLabs/raji-linux/issues'
swap "$gui" 'Please join our' 'Please visit our'
swap "$gui" 'Discord Server' 'support page'

# Our artwork instead of Bazzite's
cp "$here/icon.svg" $hicolor/scalable/apps/org.fedoraproject.AnacondaInstaller.svg
cp "$here/icon.svg" $hicolor/48x48/apps/org.fedoraproject.AnacondaInstaller.svg
cp "$here/icon-symbolic.svg" $hicolor/symbolic/apps/org.fedoraproject.AnacondaInstaller-symbolic.svg
cp "$here/logo.png" system_files/overrides/usr/share/cockpit/branding/fedora/logo.png
need "$hook" 'wget -nv -O'
sed -i '/wget -nv -O/d' "$hook"

# Background jobs the live installer does not need
cat >>"$hook" <<'EOF'

# Raji Linux OS: these belong on the installed system only
systemctl disable clamav-freshclam.service
systemctl --global disable raji-scan.path raji-daily.timer
EOF

bash -n "$hook" "$gui" titanoboa_hook_preinitramfs.sh
if grep -rnF "'bazzite*'" .; then echo "Bazzite is still referenced" >&2; exit 1; fi
echo "Installer is ready to build."
