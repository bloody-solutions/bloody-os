- Before starting work, read and follow the [Bloody Solutions guidelines](https://github.com/bloody-solutions/.github/blob/main/AGENTS.md).
- If offline, use `AGENTS.md` from a local clone of `bloody-solutions/.github`.

## Build and test

- Use Blood 0.0.30 and Clang 19 on x86-64 Linux.
- Run `make check` for kernel and host tests, lint, type checking, an image build and verification.
- Run `make` to build `build/bloody-os.img`.
- Run `make smoke` to boot the rebuilt disk with QEMU.
