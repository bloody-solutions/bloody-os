BLOOD ?= blood
QEMU ?= qemu-system-x86_64
export BLOOD_CPU := generic
export LC_ALL := C
DISK := build/bloody-os.img
VM = $(QEMU) -machine pc -m 64M -nic none -monitor none -drive file=$(DISK),format=raw,if=ide,snapshot=on -boot c

.PHONY: all check run window smoke clean
all: $(DISK)
build:
	mkdir -p $@
build/boot.o: arch/bios.inc
build/entry.o: arch/machine.inc
build/timer.o: arch/fault.inc
build/%.o: arch/%.S | build
	as --64 -o $@ $<
build/boot.bin: build/boot.o
	ld -m elf_x86_64 -Ttext 0x7c00 --oformat binary -e _start -o $@ $<
	test "$$(wc -c < $@)" -eq 512
build/obj/blood.o: $(wildcard *.blood) tools/lower.sh tools/entry.awk | build
	$(BLOOD) build --emit ir bloody_os.main -o build/ir
	sh tools/lower.sh build/ir build/obj
build/kernel.elf: arch/kernel.ld build/entry.o build/runtime.o build/timer.o build/obj/blood.o
	ld -m elf_x86_64 -nostdlib -T $< -o $@ $(filter %.o,$^)
	test -z "$$(nm -u $@)"
build/kernel.bin: build/kernel.elf
	objcopy -O binary $< $@
	test "$$(wc -c < $@)" -le 262144
$(DISK): build/boot.bin build/kernel.bin
	cat $^ > $@.tmp
	truncate -s 1M $@.tmp
	mv $@.tmp $@
check:
	$(BLOOD) test --engine vm
	$(BLOOD) check
	$(BLOOD) lint
run: $(DISK)
	$(VM) -display none -chardev stdio,id=console,signal=off -serial chardev:console
window: $(DISK)
	$(VM) -serial none
smoke: $(DISK)
	python3 checks/boot.py "$(QEMU)" $(DISK)
clean:
	rm -rf build
