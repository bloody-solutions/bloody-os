# Bloody OS 0.1

Bloody OS is a small x86-64 operating system written in [Blood](https://github.com/anomalyco/blood) and assembly. Its own BIOS loader starts a freestanding kernel with a shell, RAM files and a stack interpreter. It runs without Linux, libc or a hosted Blood runtime.

## First boot

Install [QEMU](https://www.qemu.org/download/) with x86 system emulation. The 1 MiB disk is included, so you can boot it without a compiler.

```sh
git clone https://github.com/bloody-solutions/bloody-os.git
cd bloody-os
sh start.sh
```

For a VGA window and a US keyboard, run `sh start.sh window`. On Windows, put QEMU on PATH and run `start.cmd`.

Try these commands at the `bloody-os >` prompt.

```text
info
cat welcome
run demo
write square 12 dup *
run square
ls
off
```

The two programs print 42 and 144. Use `help` for the other commands. **Files disappear on restart.** The launcher boots the disk in snapshot mode.

## How it works

The [boot sector](arch/boot.S) checks for long mode, loads the kernel and reads the BIOS memory map. The [assembly entry](arch/entry.S) sets up page tables, a stack and SSE2. An interrupt table and a 100 Hz timer let the CPU sleep between polls.

Blood handles [console output](console.blood), [keyboard and serial input](input.blood), the [shell](shell.blood) and its [commands](commands.blood), [RAM files](files.blood) and the [interpreter](program.blood).

- Programs execute left to right with a stack of 16 unsigned 64-bit numbers. Use `+`, `-`, `*`, `/`, `%`, `dup`, `swap` and `drop`. Leave one result on the stack. Invalid input, zero divisors and arithmetic overflow return to the prompt.
- The volume holds 16 files, including two examples. Names use up to 20 printable ASCII characters without spaces or slashes. The complete input line fits 192 bytes.

## Rebuild on x86-64 Linux

Install [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30), GNU make, GNU binutils, Clang 19, awk and coreutils. Python 3 and QEMU run the boot check.

```sh
make check
make
make smoke
make run
```

The build produces `build/bloody-os.img`. The launcher uses the prebuilt `boot/bloody-os.img`. Use `make window` for the rebuilt VGA version. With a versioned Clang binary, set `CLANG=clang-19` for make.

Blood 0.0.30 has no bare-metal x86 target. The build emits LLVM IR, selects kernel code and diagnostic names, and inserts a System V entry that calls the Blood main function. This adapter depends on 0.0.30's internal calling convention. It disables the red zone for interrupts and links only the kernel and assembly. Unexpected symbols fail the link. Inspect `build/kernel.elf` with `nm -u` or `readelf -l`.

### Reproduce the bundled disk

The bundled build used libLLVM 19 directly. The optional C helper below runs on the build host. Start from a clean checkout with a C compiler and libLLVM 19 installed.

```sh
mkdir -p build
cc -O2 -DFREESTANDING tools/llvm19.c -lLLVM-19 -o build/llvm19
LLVM_OBJECT="$PWD/build/llvm19" make
sha256sum -c SHA256SUMS
cmp build/bloody-os.img boot/bloody-os.img
```

## Scope

This experimental system targets QEMU PC. It uses one core and a single address space, with all code running in ring 0. It has no persistent filesystem, network, process isolation, UEFI or hardware installer. Use a VM.

Nine Blood tests, type checking, lint and an [end-to-end BIOS boot](checks/boot.py) passed on Linux. The Windows launcher is untested.
