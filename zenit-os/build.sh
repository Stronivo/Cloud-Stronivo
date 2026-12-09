#!/bin/bash
# Zenit OS — skrypt budujący obraz ISO (live + instalator).
# Wymaga: Ubuntu 24.04 (host), uprawnień root, ok. 20 GB wolnego miejsca.
# Użycie: sudo ./build.sh [bootstrap|packages|customize|iso|all]
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${WORK:-/root/zenit}"
CH="$WORK/chroot"
IMG="$WORK/image"
ART="${ART:-$HERE/assets/art}"
MIRROR="http://archive.ubuntu.com/ubuntu/"
SUITE="noble"
VERSION="1.0"
ISO="$WORK/zenit-os-$VERSION-amd64.iso"

log(){ printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

mount_chroot(){
  mountpoint -q "$CH/proc"    || mount -t proc proc "$CH/proc"
  mountpoint -q "$CH/sys"     || mount -t sysfs sys "$CH/sys"
  mountpoint -q "$CH/dev"     || mount --bind /dev "$CH/dev"
  mountpoint -q "$CH/dev/pts" || mount --bind /dev/pts "$CH/dev/pts"
  mountpoint -q "$CH/run"     || mount -t tmpfs tmpfs "$CH/run"
}
umount_chroot(){
  for m in run dev/pts dev sys proc; do
    mountpoint -q "$CH/$m" && umount -l "$CH/$m" || true
  done
}
in_chroot(){ chroot "$CH" /usr/bin/env -i HOME=/root PATH=/usr/sbin:/usr/bin:/sbin:/bin LANG=C.UTF-8 DEBIAN_FRONTEND=noninteractive "$@"; }

step_bootstrap(){
  log "Bootstrap Ubuntu $SUITE"
  mkdir -p "$WORK"
  if [ ! -x "$CH/bin/bash" ]; then
    debootstrap --arch=amd64 --variant=minbase "$SUITE" "$CH" "$MIRROR"
  fi
}

step_packages(){
  log "Instalacja pakietów"
  mount_chroot
  trap umount_chroot EXIT
  cat > "$CH/etc/apt/sources.list" <<EOF
deb $MIRROR $SUITE main restricted universe multiverse
deb $MIRROR $SUITE-updates main restricted universe multiverse
deb $MIRROR $SUITE-security main restricted universe multiverse
EOF
  # Zenit nie używa Snapa: blokujemy snapd i pakiety-przejściówki do snapów.
  cat > "$CH/etc/apt/preferences.d/zenit-no-snap" <<EOF
Package: snapd firefox chromium-browser thunderbird
Pin: release a=*
Pin-Priority: -10
EOF
  printf '#!/bin/sh\nexit 101\n' > "$CH/usr/sbin/policy-rc.d"; chmod +x "$CH/usr/sbin/policy-rc.d"
  echo "zenit" > "$CH/etc/hostname"
  in_chroot apt-get update
  in_chroot apt-get -y install --no-install-recommends software-properties-common apt-utils locales
  in_chroot locale-gen pl_PL.UTF-8 en_US.UTF-8
  in_chroot apt-get -y full-upgrade
  in_chroot apt-get -y install $(grep -v '^#' "$HERE/packages.txt" | tr '\n' ' ')
  in_chroot apt-get -y autoremove --purge
  in_chroot apt-get clean
  rm -f "$CH/usr/sbin/policy-rc.d"
  umount_chroot; trap - EXIT
}

step_customize(){
  log "Personalizacja Zenit OS"
  mount_chroot
  trap umount_chroot EXIT
  # brakujące drobiazgi (jeśli lista pakietów zmieniła się po kroku „packages”)
  printf '#!/bin/sh\nexit 101\n' > "$CH/usr/sbin/policy-rc.d"; chmod +x "$CH/usr/sbin/policy-rc.d"
  in_chroot apt-get -y install $(grep -v '^#' "$HERE/packages.txt" | tr '\n' ' ')
  in_chroot apt-get clean
  rm -f "$CH/usr/sbin/policy-rc.d"
  # domyślne konfiguracje modułów instalatora, potem nasze nadpisania
  mkdir -p "$CH/etc/calamares/modules"
  for f in "$CH"/usr/share/calamares/modules/*.conf; do
    [ -e "$f" ] && cp -n "$f" "$CH/etc/calamares/modules/"
  done
  # pliki konfiguracyjne
  cp -a "$HERE/overlay/." "$CH/"
  # grafiki
  install -Dm644 "$HERE/assets/logo.svg" "$CH/usr/share/pixmaps/zenit-logo.svg"
  install -Dm644 "$ART/logo-256.png" "$CH/usr/share/pixmaps/zenit-logo.png"
  for s in 16 22 24 32 48 64 128 256 512; do
    install -Dm644 "$ART/logo-$s.png" "$CH/usr/share/icons/hicolor/${s}x${s}/apps/zenit-logo.png"
  done
  install -Dm644 "$HERE/assets/logo.svg" "$CH/usr/share/icons/hicolor/scalable/apps/zenit-logo.svg"
  install -Dm644 "$ART/wallpaper-2560x1440.png" "$CH/usr/share/wallpapers/Zenit/contents/images/2560x1440.png"
  install -Dm644 "$ART/wallpaper-1920x1080.png" "$CH/usr/share/wallpapers/Zenit/contents/images/1920x1080.png"
  install -Dm644 "$ART/wallpaper-1920x1080.png" "$CH/usr/share/wallpapers/Zenit/contents/screenshot.png"
  install -Dm644 "$ART/logo-128.png" "$CH/etc/calamares/branding/zenit/logo.png"
  install -Dm644 "$ART/logo-512.png" "$CH/etc/calamares/branding/zenit/welcome.png"
  install -Dm644 "$ART/wallpaper-1920x1080.png" "$CH/etc/calamares/branding/zenit/slide.png"
  install -Dm644 "$ART/watermark.png" "$CH/usr/share/plymouth/themes/spinner/watermark.png"
  install -Dm644 "$ART/wallpaper-1920x1080.png" "$CH/usr/share/sddm/themes/breeze/zenit-bg.png"

  # wygląd: pakiet „Look and Feel” Zenit na bazie Breeze Dark
  LNF="$CH/usr/share/plasma/look-and-feel/org.zenit.desktop"
  rm -rf "$LNF"
  cp -a "$CH/usr/share/plasma/look-and-feel/org.kde.breezedark.desktop" "$LNF"
  python3 "$HERE/plasma/make-lnf-metadata.py" "$LNF"
  if [ ! -d "$LNF/contents/splash" ]; then
    cp -a "$CH/usr/share/plasma/look-and-feel/org.kde.breeze.desktop/contents/splash" "$LNF/contents/splash"
  fi
  # ekran ładowania pulpitu z logo Zenit zamiast logo Plasmy
  if [ -d "$LNF/contents/splash/images" ]; then
    gzip -9 -c "$HERE/assets/logo.svg" > "$LNF/contents/splash/images/plasma.svgz"
    gzip -9 -c "$HERE/plasma/empty.svg" > "$LNF/contents/splash/images/kde.svgz"
  fi
  mkdir -p "$LNF/contents/layouts"
  cp "$HERE/plasma/org.kde.plasma.desktop-layout.js" "$LNF/contents/layouts/org.kde.plasma.desktop-layout.js"

  # identyfikacja systemu (os-release przekierowany, aby aktualizacje go nie nadpisały)
  if ! in_chroot dpkg-divert --list /usr/lib/os-release | grep -q zenit; then
    in_chroot dpkg-divert --local --rename --divert /usr/lib/os-release.ubuntu --add /usr/lib/os-release
  fi
  cat > "$CH/usr/lib/os-release" <<EOF
PRETTY_NAME="Zenit OS $VERSION"
NAME="Zenit OS"
VERSION_ID="$VERSION"
VERSION="$VERSION (oparty na Ubuntu 24.04 LTS)"
VERSION_CODENAME=noble
ID=zenit
ID_LIKE="ubuntu debian"
HOME_URL="https://github.com/stronivo/cloud-stronivo"
UBUNTU_CODENAME=noble
LOGO=zenit-logo
EOF
  ln -sf ../usr/lib/os-release "$CH/etc/os-release"
  echo "Zenit OS $VERSION \\n \\l" > "$CH/etc/issue"

  # język, klawiatura, strefa czasowa
  cat > "$CH/etc/default/locale" <<EOF
LANG=pl_PL.UTF-8
LANGUAGE=pl:en
EOF
  cat > "$CH/etc/default/keyboard" <<EOF
XKBMODEL="pc105"
XKBLAYOUT="pl"
XKBVARIANT=""
XKBOPTIONS=""
BACKSPACE="guess"
EOF
  ln -sf /usr/share/zoneinfo/Europe/Warsaw "$CH/etc/localtime"
  echo "Europe/Warsaw" > "$CH/etc/timezone"

  # usługi
  in_chroot systemctl enable NetworkManager sddm bluetooth 2>/dev/null || true
  in_chroot systemctl set-default graphical.target
  # ekran startowy
  in_chroot update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/spinner/spinner.plymouth 200
  in_chroot update-alternatives --set default.plymouth /usr/share/plymouth/themes/spinner/spinner.plymouth
  # programy Zenit
  chmod 755 "$CH/usr/bin/zenit-welcome" "$CH/usr/bin/zenit-install"
  chmod 755 "$CH/etc/skel/Pulpit/zenit-install.desktop"
  in_chroot update-icon-caches /usr/share/icons/hicolor || true
  in_chroot glib-compile-schemas /usr/share/glib-2.0/schemas 2>/dev/null || true
  in_chroot update-initramfs -u -k all
  umount_chroot; trap - EXIT
}

step_iso(){
  log "Budowanie obrazu ISO"
  umount_chroot
  rm -rf "$IMG"; mkdir -p "$IMG/casper" "$IMG/boot/grub/i386-pc" "$IMG/EFI/boot" "$IMG/.disk"
  KVER=$(ls "$CH/boot" | sed -n 's/^vmlinuz-//p' | sort -V | tail -1)
  cp "$CH/boot/vmlinuz-$KVER" "$IMG/casper/vmlinuz"
  cp "$CH/boot/initrd.img-$KVER" "$IMG/casper/initrd"
  in_chroot dpkg-query -W --showformat='${Package} ${Version}\n' > "$IMG/casper/filesystem.manifest"
  grep -E '^(casper|calamares|calamares-[a-z-]+) ' "$IMG/casper/filesystem.manifest" | cut -d' ' -f1 > "$IMG/casper/filesystem.manifest-remove" || true
  mksquashfs "$CH" "$IMG/casper/filesystem.squashfs" -comp xz -b 1M -noappend -wildcards \
    -e 'boot/initrd.img-*' -e 'proc/*' -e 'sys/*' -e 'dev/*' -e 'run/*' -e 'tmp/*' -e 'var/cache/apt/archives/*.deb'
  du -sx --block-size=1 "$CH" | cut -f1 > "$IMG/casper/filesystem.size"
  echo "Zenit OS $VERSION amd64 ($(date +%Y%m%d))" > "$IMG/.disk/info"
  cat > "$IMG/boot/grub/grub.cfg" <<'EOF'
search --no-floppy --set=root --file /.disk/info
set default=0
set timeout=5
loadfont unicode
insmod all_video
insmod gfxterm
set gfxmode=auto
terminal_output gfxterm
set menu_color_normal=white/black
set menu_color_highlight=black/light-cyan
menuentry "Uruchom Zenit OS" {
  linux /casper/vmlinuz boot=casper quiet splash locale=pl_PL.UTF-8 keyboard-configuration/layoutcode=pl ---
  initrd /casper/initrd
}
menuentry "Uruchom Zenit OS (tryb bezpieczny grafiki)" {
  linux /casper/vmlinuz boot=casper nomodeset locale=pl_PL.UTF-8 keyboard-configuration/layoutcode=pl ---
  initrd /casper/initrd
}
if [ "$grub_platform" = "efi" ]; then
menuentry "Ustawienia firmware UEFI" { fwsetup }
fi
menuentry "Uruchom ponownie" { reboot }
menuentry "Wyłącz" { halt }
EOF
  cp /usr/share/grub/unicode.pf2 "$IMG/boot/grub/" 2>/dev/null || cp "$CH/usr/share/grub/unicode.pf2" "$IMG/boot/grub/"

  # UEFI + Secure Boot: podpisany shim i podpisany GRUB (wersja na płyty) z Ubuntu
  # (shimx64.efi.signed to dowiązanie absolutne do /etc/alternatives, więc bierzemy plik .latest)
  SHIM="$CH/usr/lib/shim/shimx64.efi.signed.latest"
  [ -f "$SHIM" ] || SHIM="$CH$(chroot "$CH" readlink -f /usr/lib/shim/shimx64.efi.signed)"
  GCD="$CH/usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed"
  MM="$CH/usr/lib/shim/mmx64.efi"
  cp "$SHIM" "$IMG/EFI/boot/bootx64.efi"
  cp "$GCD"  "$IMG/EFI/boot/grubx64.efi"
  cp "$MM"   "$IMG/EFI/boot/mmx64.efi"
  EFIIMG="$WORK/efiboot.img"
  rm -f "$EFIIMG"
  mkfs.vfat -C "$EFIIMG" 10240 >/dev/null
  mmd -i "$EFIIMG" ::/EFI ::/EFI/BOOT
  mcopy -i "$EFIIMG" "$SHIM" ::/EFI/BOOT/BOOTX64.EFI
  mcopy -i "$EFIIMG" "$GCD"  ::/EFI/BOOT/grubx64.efi
  mcopy -i "$EFIIMG" "$MM"   ::/EFI/BOOT/mmx64.efi

  # BIOS (starsze komputery)
  cp "$CH"/usr/lib/grub/i386-pc/*.mod "$CH"/usr/lib/grub/i386-pc/*.lst "$IMG/boot/grub/i386-pc/"
  grub-mkimage -O i386-pc-eltorito -d "$CH/usr/lib/grub/i386-pc" -p /boot/grub \
    -o "$IMG/boot/grub/i386-pc/eltorito.img" \
    biosdisk iso9660 part_msdos part_gpt fat ext2 normal search search_fs_file configfile linux echo test all_video gfxterm font

  rm -f "$ISO"
  xorriso -as mkisofs -r -V "ZENIT_OS" -J -joliet-long -l -iso-level 3 \
    --grub2-mbr "$CH/usr/lib/grub/i386-pc/boot_hybrid.img" \
    -partition_offset 16 --mbr-force-bootable \
    -append_partition 2 0xef "$EFIIMG" -appended_part_as_gpt \
    -c boot.catalog \
    -b boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
    -eltorito-alt-boot -e '--interval:appended_partition_2:::' -no-emul-boot \
    -o "$ISO" "$IMG"
  ( cd "$WORK" && sha256sum "$(basename "$ISO")" > "$(basename "$ISO").sha256" )
  ls -lh "$ISO"
}

case "${1:-all}" in
  bootstrap) step_bootstrap ;;
  packages)  step_packages ;;
  customize) step_customize ;;
  iso)       step_iso ;;
  all)       step_bootstrap; step_packages; step_customize; step_iso ;;
  *) echo "Użycie: $0 [bootstrap|packages|customize|iso|all]"; exit 1 ;;
esac
