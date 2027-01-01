# Saved sessions

Run `make saved` for the serial console with a private `bloody-os.state`
file in the current directory. With the VM kit use `./launcher bundled-saved`.
Shut down with `off` before backing up or moving this file. Keep the directory
private. Only use a local filesystem that supports hard links.

## Choices

- RAM sessions have zero disk I/O. Restarting clears every change.
- One disk copy would use less space but a partial write could lose all files.
- Saved sessions use two alternating 4 KiB copies. Every change costs one
  full copy and a cache flush. The older copy survives an interrupted write.
- The smoke test measures durability by starting distinct QEMU processes,
  damaging the newest copy and checking the surviving contents after boot.

## Limits

This is a fixed-size text volume for the QEMU PC guest. The same 16 names
and 192-byte file limit apply in both modes. The format is private to Bloody OS.
There is no encryption, authentication or secure deletion. Keep backups.

## Disk format and recovery

The launcher creates a 1 MiB file with mode 0600. It refuses to attach symlinks,
hard links, other file sizes or unknown headers. The guest checks the primary
IDE slave's serial, capacity and sector zero. The first 20 bytes must be
`BLOODYOS-DEDICATED01`, followed by 492 zeros. Every other device stays
untouched. Check for **Saved session** when the prompt appears.

Each copy occupies eight 512-byte sectors, starting at sector 1 or 9. The
first four bytes hold a little-endian generation number. The next four hold
the FNV-1a checksum of the remaining 4,092 bytes, including the generation.
Each of 16 entries has two one-byte lengths followed by 20 name bytes and
192 data bytes. Unused payload and padding are zero on write.

At startup the kernel takes the highest valid generation. Zero seeds the two
demo files. Writes stop at generation 4,294,967,295. A disk error blocks
further changes until restart. Keep a copy of the damaged disk before trying
to recover it. If both copies fail validation, the guest disables writes and
exposes only the initial examples. To start fresh, shut down and move the
old image out of the way.

## Cost of saving

Run `make` and `build/host bench-state` on x86-64 Linux. The Blood benchmark
starts a fresh VM per sample and a temporary image per saved session. One
warm-up write precedes a timed batch of 32 alternating replacements. It waits
for each acknowledgement and prompt, then verifies the final calculation.
Seven pairs follow one discarded pair, alternating which mode goes first.

| Mode | Median per batch | Minimum | Maximum |
| --- | ---: | ---: | ---: |
| RAM | 19.085 ms | 17.853 ms | 57.195 ms |
| Saved | 48.270 ms | 35.834 ms | 99.784 ms |

Measured with Blood 0.0.30 and QEMU 10.0.2 TCG, one CPU, 64 MiB guest RAM
on an AMD EPYC 9V45 Linux VM. Times include serial and host scheduling.
The saved mode pays for checksums, programmed I/O and a flush per change.
These figures describe the QEMU guest on this host filesystem.
