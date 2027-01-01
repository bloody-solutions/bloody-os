#!/bin/sh
set -eu
# No Linux startup, TLS, system libraries or hosted runtime in the kernel.
src=$1
dest=$2
mkdir -p "$dest"
compile() {
    if [ -n "${LLVM_OBJECT:-}" ]; then
        "$LLVM_OBJECT" "$1" "$2"
    else
        "${CLANG:-clang}" -x ir -c -O2 -ffreestanding -mno-red-zone -fno-stack-protector \
            -fno-asynchronous-unwind-tables "$1" -o "$2"
    fi
}
awk '/^target / || /^@\.fn_.* = hidden /' "$src"/*-entry.ll > "$dest/names.ll"
compile "$dest/names.ll" "$dest/names.o"
set -- "$dest/names.o"
for f in "$src"/*-shard_[0-9]*.ll; do
    out="$dest/$(basename "$f" .ll)"
    awk -f tools/entry.awk "$f" > "$out.ll"
    compile "$out.ll" "$out.o"
    set -- "$@" "$out.o"
done
ld -r -o "$dest/blood.o" "$@"
nm "$dest/blood.o" | grep -q ' T bloody_os_main$' || {
    echo 'Unexpected Blood entry ABI. Use Blood 0.0.30.' >&2
    exit 1
}
