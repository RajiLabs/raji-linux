#!/bin/bash
# Raji Linux OS build recipe. Runs once, inside the image, on GitHub's servers.
set -ouex pipefail

KEY=/ctx/system_files/etc/pki/containers/raji-linux.pub
if [[ ! -s "$KEY" ]]; then
    echo "Missing signing key: run setup.ps1 first." >&2
    exit 1
fi

cp -Rvf /ctx/system_files/. /
chmod 0755 /usr/bin/raji /usr/libexec/raji-*
chmod 0644 /etc/pki/containers/raji-linux.pub

### PowerShell 7: the Raji Labs app and scripts run on it. Pinned version, checksum verified.
PS_VER=7.7.1
PS_SHA=a65a8c81e51dbc4d4f492c737b0a0c635444107748bfb470b04819932dde79eb
curl -fsSL --retry 3 -o /tmp/pwsh.tgz \
    "https://github.com/PowerShell/PowerShell/releases/download/v${PS_VER}/powershell-${PS_VER}-linux-x64.tar.gz"
echo "${PS_SHA}  /tmp/pwsh.tgz" | sha256sum --check
install -d /usr/lib/powershell
tar -xzf /tmp/pwsh.tgz -C /usr/lib/powershell --no-same-owner
chmod 0755 /usr/lib/powershell/pwsh
ln -sf /usr/lib/powershell/pwsh /usr/bin/pwsh
# What the Raji Labs foundation needs: graphics card check, encrypted keyring
dnf5 install -y libicu pciutils libsecret
# Security and repair tools, and the menus
dnf5 install -y clamav clamav-freshclam usbguard kdialog testdisk ddrescue nmap smartmontools
HOME=/tmp pwsh -NoProfile -Command '"PowerShell $($PSVersionTable.PSVersion) works"'

### Raji AI engine (llama.cpp, Vulkan). Pinned version, checksum verified. The model is downloaded only if the user asks.
AI_VER=b13638
AI_SHA=e5cccb60b9e434a8a45cd838684c584ea2aa761d6d855e194241283645d9095d
curl -fsSL --retry 3 -o /tmp/ai.tgz \
    "https://github.com/ggml-org/llama.cpp/releases/download/${AI_VER}/llama-${AI_VER}-bin-ubuntu-vulkan-x64.tar.gz"
echo "${AI_SHA}  /tmp/ai.tgz" | sha256sum --check
install -d /usr/lib/raji-ai
tar -xzf /tmp/ai.tgz -C /usr/lib/raji-ai --strip-components=1 --no-same-owner
if ldd /usr/lib/raji-ai/llama-server /usr/lib/raji-ai/libggml-vulkan.so | grep 'not found'; then exit 1; fi
/usr/lib/raji-ai/llama-server --version

### Legal notices travel with the system
install -Dm 0644 /ctx/NOTICE /usr/share/doc/raji-linux-os/NOTICE
test -s /usr/lib/powershell/LICENSE.txt
test -s /usr/lib/raji-ai/LICENSE

### Identity. ID stays "bazzite" so upstream tools and updates keep working.
sed -i \
    -e 's|^PRETTY_NAME=.*|PRETTY_NAME="Raji Linux OS 0.2.1 (based on Bazzite)"|' \
    -e 's|^DEFAULT_HOSTNAME=.*|DEFAULT_HOSTNAME="raji"|' \
    /usr/lib/os-release
grep -q 'Raji Linux OS' /usr/lib/os-release

### Only accept Raji Linux OS updates signed with our key
POLICY=/etc/containers/policy.json
jq '.transports.docker["ghcr.io/rajilabs/raji-linux"] = [{
      "type": "sigstoreSigned",
      "keyPath": "/etc/pki/containers/raji-linux.pub",
      "signedIdentity": {"type": "matchRepository"}
    }]' "$POLICY" > /tmp/policy.json
install -m 0644 /tmp/policy.json "$POLICY"

### Firewall: block unsolicited inbound traffic, SSH included
firewall-offline-cmd --set-default-zone=public
firewall-offline-cmd --zone=public --remove-service-from-zone=ssh
systemctl enable firewalld.service

### Remote login off by default
systemctl disable sshd.service

### Automatic protections: on by default, each with a toggle in Raji Security
getent passwd clamupdate
systemctl enable clamav-freshclam.service
systemctl disable usbguard.service
systemctl --global enable raji-scan.path raji-daily.timer
