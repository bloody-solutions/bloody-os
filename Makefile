export BLOOD ?= blood
export BLOOD_CPU := generic
export LC_ALL := C
HOST := build/host
DISK := build/bloody-os.img

.PHONY: all check test typecheck lint host-check host-test host-build run saved window smoke bundled verify benchmark clean
all: $(DISK)

$(HOST): $(wildcard host/*.blood) Makefile
	mkdir -p build
	$(MAKE) -C host -f ../Makefile host-build
host-build:
	$(BLOOD) build -o ../build/host

$(DISK): $(HOST) $(wildcard *.blood)
	$(HOST) disk

check: typecheck lint test host-check $(DISK) verify
typecheck:
	$(BLOOD) check
lint:
	$(BLOOD) lint
test:
	$(BLOOD) test --engine vm
host-check:
	$(MAKE) -C host -f ../Makefile host-test
host-test:
	$(BLOOD) check
	$(BLOOD) lint
	$(BLOOD) test --engine native

run saved window smoke benchmark: $(DISK)
	$(HOST) $@
bundled verify: $(HOST)
	$(HOST) $@
clean:
	rm -rf build
