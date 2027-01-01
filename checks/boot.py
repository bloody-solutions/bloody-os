"""Exercise the actual guest through its serial console, using only the standard library."""
import os
import select
import subprocess
import sys
import time
from pathlib import Path


class Guest:
    def __init__(self, args):
        self.proc = subprocess.Popen(args, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                     stderr=subprocess.STDOUT, bufsize=0)
        self.log = b""
        self.offset = 0

    def send(self, line):
        self.proc.stdin.write(line.encode("ascii") + b"\n")

    def expect(self, marker, seconds=25):
        goal = marker.encode("ascii")
        deadline = time.monotonic() + seconds
        while goal not in self.log[self.offset:]:
            left = deadline - time.monotonic()
            if left <= 0 or not select.select([self.proc.stdout], [], [], left)[0]:
                raise TimeoutError(f"Waiting for {marker!r}")
            part = os.read(self.proc.stdout.fileno(), 8192)
            if not part:
                raise RuntimeError(f"Guest stopped before {marker!r}")
            self.log += part.replace(b"\r", b"")
        self.offset = self.log.index(goal, self.offset) + len(goal)

    def close(self):
        try:
            if self.proc.poll() is None:
                self.proc.terminate()
                self.proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            self.proc.kill()
            self.proc.wait()
        finally:
            print(self.log.decode("utf-8", "replace"), end="")


def check(qemu, image):
    data = Path(image).read_bytes()
    assert len(data) == 1048576 and data[510:512] == b"\x55\xaa"
    guest = Guest([qemu, "-machine", "pc", "-m", "64M", "-display", "none", "-nic", "none",
                   "-monitor", "none", "-serial", "stdio", "-no-reboot", "-boot", "c",
                   "-drive", f"file={image},if=ide,format=raw,snapshot=on"])
    try:
        guest.expect("Bloody OS 0.1")
        guest.expect("bloody-os > ")
        time.sleep(1.1)
        for cmd, reply in [
            ("info", "KiB usable    up "),
            ("run demo", "= 42"),
            ("write square 12 dup *", "Saved in RAM."),
            ("run square", "= 144"),
            ("eval 5 0 /", "Invalid program"),
            ("eval 18446744073709551615 1 +", "Invalid program"),
            ("cat square", "\n12 dup *"),
            ("rm square", "Removed."),
            ("cat square", "No such file."),
            ("ls", "14 slots free"),
            ("help", "Execute a saved program"),
            ("echo hix\x08", "\nhi\n"),
            ("eval 7 9 *", "= 63"),
        ]:
            guest.send(cmd)
            guest.expect(reply)
            guest.expect("bloody-os > ")
        assert b"up 0 s" not in guest.log
        guest.send("off")
        guest.expect("Powering off.")
        assert guest.proc.wait(timeout=5) == 0
    finally:
        guest.close()
    print("PASS  Bloody OS BIOS, timer, shell, files, programs and shutdown")


if __name__ == "__main__":
    check(*sys.argv[1:])
