# Checking a boot disk

The Blood host tool checks the exact 1 MiB length and BIOS signature before computing the disk checksum. GNU coreutils can hash arbitrary files and stream large inputs. We compared the time taken to read the same rebuilt image and print the same SHA-256 line.

## Reproduce

Install the [build dependencies](README.md) and GNU coreutils. In a clean checkout run

```sh
make
build/host checksum
sha256sum build/bloody-os.img
make benchmark
```

The [Blood harness](host/benchmark.blood) times each subprocess from launch to exit with a monotonic timer. It compares all output bytes and checks exit status outside the timed interval. It discards one warm-up pair and alternates the order over 20 measured pairs. The median averages the two middle readings. Raw output is in nanoseconds.

## Results

Linux 6.18.64 x86-64, shared VM reporting AMD EPYC 9V45, nine virtual CPUs and about 9.7 GiB RAM. Blood 0.0.30, generic CPU target, LLVM 19.1.7 and GNU coreutils 9.7. Each command read the same 1,048,576 bytes on this host.

| Run | Command | Median (ms) | Min (ms) | Max (ms) |
| --- | --- | ---: | ---: | ---: |
| 1 | Blood | 1.628 | 1.431 | 3.559 |
| 1 | sha256sum | 2.130 | 1.828 | 3.719 |
| 2 | Blood | 1.720 | 1.482 | 4.052 |
| 2 | sha256sum | 2.402 | 2.006 | 3.991 |

All checksums agreed. The Blood command had lower medians in these runs and a slightly higher worst time in run two. Both used warm filesystem caches. The command includes startup, so the results do not isolate hashing performance or predict guest boot speed. Blood reads the entire fixed-size image into memory.
