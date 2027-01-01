# Bloody OS 0.1

A small x86-64 operating system with its own kernel. All project source code is Blood, including the BIOS loader generator, hardware interface, kernel, launcher and tests. The guest runs without Linux, libc or a hosted Blood runtime.

## First boot

Install [QEMU](https://www.qemu.org/download/) with x86 system emulation. The [bundled 1 MiB disk](boot/bloody-os.img) boots without a compiler. Run this command from the checkout on Linux or Windows.

```text
qemu-system-x86_64 -machine pc -m 64M -nic none -monitor none -drive file=boot/bloody-os.img,format=raw,if=ide,snapshot=on -boot c -display none -serial stdio
```

With the build tools installed, `make bundled` opens the same disk in the Blood launcher. Both consoles share one shell. Try these commands.

```text
info
cat welcome
run demo
write square 12 dup *
run square
ls
off
```

The two programs should print 42 and 144. Files live in RAM and disappear on restart. Use `help` for more commands.

## Build and test

On x86-64 Linux, install [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30), GNU Make, GNU binutils and Clang 19. If Clang is versioned, set `BLOOD_CC` and `CLANG` to its absolute path.

```sh
make check
make smoke
make run
```

- `make` builds `build/bloody-os.img`. Use `make window` for the rebuilt VGA version.
- `make check` builds the image, checks types and lint, runs nine kernel tests and eight native host tests, and checks the bundled disk against [SHA256SUMS](SHA256SUMS).
- `make smoke` uses the [Blood console test](host/vm.blood) to boot the rebuilt disk. It exercises timer ticks, arithmetic errors, RAM files, reboot and poweroff.
- `make benchmark` compares the Blood disk checksum command with GNU coreutils. See [measurements](BENCHMARKS.md).
- `make clean` removes the build directory.

## How the kernel starts

The [Blood x86 encoder](host/pc.blood) resolves named addresses and relative branches. It generates a [512-byte boot sector](host/pc_boot.blood), the [transition to long mode](host/pc_entry.blood), memory operations, hardware access and [interrupt handlers](host/pc_timer.blood). There are no separate assembly sources. The BIOS reads 512 sectors into memory at 64 KiB. The first page contains the generated entry code and hardware routines.

Blood 0.0.30 emits hosted LLVM IR. The [build driver](host/lower.blood) selects the kernel and diagnostics, disables the red zone for interrupts and exposes the kernel entry. Clang lowers it to machine code. GNU ld resolves the symbols. The [image builder](host/disk.blood) checks ELF segments and places the kernel at 0x11000. Use `nm -u build/kernel.elf` to check for unresolved symbols.

The [console](console.blood), [keyboard](input.blood), [shell](shell.blood), [RAM files](files.blood) and [program interpreter](program.blood) run directly in the kernel. A 100 Hz timer wakes the CPU between polls.

## Scope

Experimental QEMU PC guest with one CPU and a single address space. All code runs in ring 0. There is no persistent filesystem, network, isolation between programs, UEFI or hardware installer. Use a VM.

The included disk was built with Blood 0.0.30 and LLVM 19 on Linux. We tested the serial console under QEMU 10.0.2 on Linux. A different LLVM build may produce a different disk checksum.
