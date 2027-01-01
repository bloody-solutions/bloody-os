OUTPUT_FORMAT(elf64-x86-64)
OUTPUT_ARCH(i386:x86-64)
ENTRY(kernel_entry)

PHDRS {
    code PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
    zero PT_LOAD FLAGS(6);
}

SECTIONS {
    . = 0x10000;
    .text : {
        KEEP(*(.text.boot))
        *(.text .text.*)
    } :code
    .rodata : ALIGN(16) {
        *(.rodata .rodata.*)
    } :code
    .data : ALIGN(16) {
        *(.data .data.* .got .got.*)
    } :data
    ASSERT(kernel_entry == 0x10000, "kernel_entry must be first")
    ASSERT(. <= 0x50000, "kernel exceeds 512 disk sectors")

    /* Skip the legacy VGA and BIOS region. The stack grows down from 8 MiB. */
    . = 0x100000;
    .bss (NOLOAD) : ALIGN(16) {
        __bss_start = .;
        *(.bss .bss.* COMMON)
        . = ALIGN(16);
        __bss_end = .;
    } :zero
    __stack_top = 0x800000;
    ASSERT(__bss_end <= 0x700000, "less than 1 MiB of stack remains")

    /DISCARD/ : {
        *(.eh_frame .eh_frame.* .comment .note.* .llvm_addrsig)
    }
}
