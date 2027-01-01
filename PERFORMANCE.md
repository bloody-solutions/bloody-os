# Console latency on a QEMU PC

The median batch of 64 `run demo` commands fell from 641 ms to 23 ms.
With a 100 Hz polling loop the old kernel could sleep for up to 10 ms after
each prompt. It was simple and used little CPU. COM1 and the keyboard now
wake the halted CPU on input. A final check with interrupts masked avoids
missing an arrival between checking the ports and going to sleep.

The old VGA driver copied 2,000 cells per scroll. The new one normally clears
80 and moves the display start. It copies 1,920 additional cells once per
175 scrolls, when the viewport returns to the start of video memory.
Printing a string also sets the cursor once. The new kernel probes for a
state disk and the BIOS loader now reads only occupied 32 KiB chunks.

## Reproduce

Build the current disk, then compare against the [previous disk](https://github.com/bloody-solutions/bloody-os/tree/c88537f570ae99a40b14b7e78907403e7a98eaca).
Use a checkout containing both commits.

```sh
make
git show c88537f570ae99a40b14b7e78907403e7a98eaca:boot/bloody-os.img > build/before.img
build/host bench-guest build/before.img
```

[The Blood harness](host/vm_benchmark.blood) boots each disk in a fresh
QEMU process with a one-CPU PC, TCG, 64 MiB RAM, IDE snapshot, serial I/O
and no network or data disk. It measures startup to the first prompt,
then the wall time to send each batch, checking every response and prompt.
One warm-up pair precedes seven measured pairs, alternating order.

## Results

Three runs on the same shared x86-64 Linux 6.18.64 VM reporting an AMD
EPYC 9V45, nine virtual CPUs and 9.7 GiB RAM. Both disks use Blood 0.0.30
and LLVM 19. QEMU 10.0.2. All cells are batch medians in milliseconds.

| Workload | Image | Run 1 | Run 2 | Run 3 |
| --- | --- | ---: | ---: | ---: |
| Boot | Before | 96.952 | 121.102 | 101.688 |
| Boot | Current | 144.015 | 89.493 | 79.753 |
| 64 × `run demo` | Before | 640.668 | 640.667 | 641.718 |
| 64 × `run demo` | Current | 23.787 | 21.555 | 23.477 |
| 24 × `help` | Before | 245.236 | 254.403 | 254.956 |
| 24 × `help` | Current | 30.534 | 29.670 | 25.563 |

The headline uses the median of the three run medians. Startup was slower
in run one and varied substantially. These timings include QEMU scheduling,
serial traffic and VGA writes. The help text changed with the new storage
modes. See [saved write performance](STORAGE.md) for a separate test.
