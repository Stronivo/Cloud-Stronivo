#!/bin/bash
# Uruchamia ISO Zenit OS w QEMU i co INTERVAL sekund zapisuje zrzut ekranu.
# Użycie: tests/qemu-boot.sh <iso|none> <katalog_zrzutów> <tryb: uefi-sb|uefi|bios> [czas_s] [dysk.qcow2]
set -u
ISO="$1"; OUT="$2"; MODE="${3:-uefi-sb}"; DURATION="${4:-900}"; DISK="${5:-}"
INTERVAL="${INTERVAL:-30}"
mkdir -p "$OUT"
MON="$OUT/monitor.sock"
rm -f "$MON"
ARGS=(-m 6144 -smp 4 -accel tcg,thread=multi -vga virtio -display none
      -monitor "unix:$MON,server,nowait" -qmp "unix:$OUT/qmp.sock,server,nowait"
      -serial "file:$OUT/serial.log"
      -netdev user,id=n0 -device virtio-net-pci,netdev=n0
      -device qemu-xhci,id=xhci -device usb-tablet,bus=xhci.0)
case "$MODE" in
  uefi-sb)
    cp /usr/share/OVMF/OVMF_VARS_4M.ms.fd "$OUT/vars.fd"
    ARGS+=(-machine q35,smm=on -global driver=cfi.pflash01,property=secure,value=on
           -drive if=pflash,format=raw,unit=0,file=/usr/share/OVMF/OVMF_CODE_4M.secboot.fd,readonly=on
           -drive if=pflash,format=raw,unit=1,file="$OUT/vars.fd") ;;
  uefi)
    cp /usr/share/OVMF/OVMF_VARS_4M.fd "$OUT/vars.fd"
    ARGS+=(-machine q35
           -drive if=pflash,format=raw,unit=0,file=/usr/share/OVMF/OVMF_CODE_4M.fd,readonly=on
           -drive if=pflash,format=raw,unit=1,file="$OUT/vars.fd") ;;
  bios) ARGS+=(-machine pc) ;;
esac
[ "$ISO" != none ] && ARGS+=(-drive file="$ISO",media=cdrom,readonly=on,if=none,id=cd -device ide-cd,drive=cd,bootindex=1)
[ -n "$DISK" ] && ARGS+=(-drive file="$DISK",if=virtio,format=qcow2)

qemu-system-x86_64 "${ARGS[@]}" &
QPID=$!
echo "$QPID" > "$OUT/qemu.pid"
T=0
while kill -0 "$QPID" 2>/dev/null && [ "$T" -lt "$DURATION" ]; do
  sleep "$INTERVAL"; T=$((T+INTERVAL))
  if [ -S "$MON" ]; then
    echo "screendump $OUT/shot.ppm" | socat - "UNIX-CONNECT:$MON" >/dev/null 2>&1
    [ -f "$OUT/shot.ppm" ] && convert "$OUT/shot.ppm" "$OUT/t$(printf '%04d' "$T").png" 2>/dev/null
    echo "t=$T"
  fi
done
echo "koniec testu po ${T}s"
[ "${KEEP:-0}" = 1 ] || kill "$QPID" 2>/dev/null
