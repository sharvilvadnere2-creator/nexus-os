#!/bin/bash
# NEXUS OS v0.1 build. Run as root on Debian 13 (the GitHub workflow does this).
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
WORK=/var/tmp/nexus-build
OUT="$SRC/out"
[ "$(id -u)" = 0 ] || { echo "Run as root."; exit 1; }
grep -q 'VERSION_CODENAME=trixie' /etc/os-release || { echo "Needs Debian 13."; exit 1; }
[ ! -e "$WORK" ] || { echo "$WORK already exists. Remove it yourself, then retry."; exit 1; }

# Stop early if an upload dropped any project file.
for f in \
  config/package-lists/nexus.list.chroot \
  config/hooks/normal/9000-nexus.hook.chroot \
  config/includes.chroot/etc/default/zramswap \
  config/includes.chroot/etc/skel/.config/autostart/nexus-wallpaper.desktop \
  config/includes.chroot/etc/skel/.config/gtk-3.0/gtk.css \
  config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml \
  config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml \
  config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml \
  config/includes.chroot/etc/systemd/system/nexus-smoketest.service \
  config/includes.chroot/etc/udev/rules.d/99-nexus-protect-internal.rules \
  config/includes.chroot/usr/local/bin/nexus-gaming-mode \
  config/includes.chroot/usr/local/bin/nexus-launcher \
  config/includes.chroot/usr/local/bin/nexus-ram-report \
  config/includes.chroot/usr/local/bin/nexus-smoketest \
  config/includes.chroot/usr/local/bin/nexus-wallpaper \
  config/includes.chroot/usr/share/applications/nexus-launcher.desktop \
  config/includes.chroot/usr/share/applications/nexus-ram.desktop \
  config/includes.chroot/usr/share/nexus/wallpaper.svg \
; do
  [ -f "$SRC/$f" ] || { echo "Missing project file: $f"; exit 1; }
done

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y live-build xorriso qemu-system-x86

mkdir -p "$WORK" "$OUT"
cd "$WORK"
lb config \
  --distribution trixie \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --archive-areas "main contrib non-free non-free-firmware" \
  --debian-installer none \
  --apt-recommends false \
  --firmware-chroot false \
  --firmware-binary false \
  --uefi-secure-boot auto \
  --iso-volume NEXUSOS \
  --bootappend-live "boot=live components username=nexus hostname=nexus noautomount"

cp -a "$SRC/config/." config/
# Files uploaded from Windows may have CRLF line endings and no execute bit.
find config/includes.chroot config/hooks/normal config/package-lists -type f -exec sed -i 's/\r$//' {} +
chmod +x config/hooks/normal/*.hook.chroot config/includes.chroot/usr/local/bin/*

lb build 2>&1 | tee "$OUT/build.log"
cp live-image-amd64.hybrid.iso "$OUT/nexus-os-0.1-amd64.iso"
(cd "$OUT" && sha256sum nexus-os-0.1-amd64.iso > SHA256SUMS.txt)

# Boot test: starts the live system in QEMU. It does NOT test the ISO boot menu or your GPU.
mkdir test
xorriso -osirrox on -indev "$OUT/nexus-os-0.1-amd64.iso" -extract /live test/live
KERNEL=$(ls test/live/vmlinuz* | head -n1)
INITRD=$(ls test/live/initrd* | head -n1)
ACCEL=tcg; [ -w /dev/kvm ] && ACCEL=kvm
timeout 1500 qemu-system-x86_64 -accel "$ACCEL" -m 4096 -smp 4 -vga std -display none -net none \
  -no-reboot -kernel "$KERNEL" -initrd "$INITRD" -cdrom "$OUT/nexus-os-0.1-amd64.iso" \
  -append "boot=live components username=nexus hostname=nexus noautomount console=ttyS0 nexus.smoketest" \
  -serial file:"$OUT/boot-test.log" || true

grep -q "NEXUS-SMOKE: PASS" "$OUT/boot-test.log" || { echo "BOOT TEST FAILED, see boot-test.log"; exit 1; }
sed -n '/NEXUS-SMOKE/,/NEXUS-END/p' "$OUT/boot-test.log"
