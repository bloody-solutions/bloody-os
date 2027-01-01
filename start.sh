#!/bin/sh
set -eu
cd "$(dirname "$0")"
vm=${QEMU:-qemu-system-x86_64}
command -v "$vm" >/dev/null 2>&1 || {
    echo 'Install QEMU with x86 system emulation, then run sh start.sh again.' >&2
    exit 1
}
set -- "${1:-terminal}" -machine pc -m 64M -nic none -monitor none \
    -drive file=boot/bloody-os.img,format=raw,if=ide,snapshot=on -boot c
mode=$1
shift
case "$mode" in
    terminal) exec "$vm" "$@" -display none -chardev stdio,id=console,signal=off -serial chardev:console ;;
    window) exec "$vm" "$@" -serial none ;;
    *) echo 'Use sh start.sh or sh start.sh window.' >&2; exit 2 ;;
esac
