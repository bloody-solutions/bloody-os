# Bloody OS 0.1

An experimental x86-64 kernel written in Blood. It boots directly from a BIOS disk without Linux, libc or a hosted runtime.

[Architecture · C1 and C2](https://github.com/bloody-solutions/bloody-os/blob/main/ARCHITECTURE.md) · [Storage and recovery](STORAGE.md) · [Disk benchmarks](BENCHMARKS.md) · [Guest latency](PERFORMANCE.md)

Use a VM. One CPU runs everything in ring 0 without program isolation. No network, UEFI or hardware installer.

## Boot without a compiler

Boot the [bundled disk](boot/bloody-os.img) with [QEMU](https://www.qemu.org/download/) on Linux or Windows.

```text
qemu-system-x86_64 -machine pc -m 64M -nic none -monitor none -drive file=boot/bloody-os.img,format=raw,if=ide,snapshot=on -boot c -display none -serial stdio
```

`run demo` prints 42. This session loses changes at shutdown. Both modes allow 16 text files of 192 bytes each.

## Build and test

Use x86-64 Linux, [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30), GNU Make, binutils and Clang 19. If Clang is versioned, set `BLOOD_CC` and `CLANG` to its absolute path.

- `make` builds [the disk](host/disk.blood) at `build/bloody-os.img`. Boot with `make run` for serial or `make window` for VGA.
- `make saved` persists files. Run `off` before backing up `bloody-os.state`.
- `make check` runs host and kernel tests and verifies the [bundled checksum](SHA256SUMS). `make smoke` [boots both consoles](host/vm.blood) and checks recovery.
- `make benchmark` compares disk checksums with GNU coreutils.

[x86 encoder](host/pc.blood) · [Kernel build](host/lower.blood) · [Boot sector](host/pc_boot.blood) · [Interrupts](host/pc_timer.blood)
