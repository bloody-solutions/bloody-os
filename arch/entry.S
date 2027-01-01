# First bytes of kernel.bin, loaded at 0x10000 by boot.S.
.section .text.boot,"ax",@progbits
.code32
.globl kernel_entry
kernel_entry:
    movw $0x10, %ax
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %ss
    movw %ax, %fs
    movw %ax, %gs
    movl $0x7c00, %esp
    cld

    # PML4, PDPT and a single page directory of 512 x 2 MiB.
    xorl %eax, %eax
    movl $0x1000, %edi
    movl $3072, %ecx
    rep stosl
    movl $0x2003, 0x1000
    movl $0x3003, 0x2000
    movl $0x3000, %edi
    movl $0x83, %eax
    movl $512, %ecx
1:
    movl %eax, (%edi)
    addl $0x200000, %eax
    addl $8, %edi
    loop 1b

    movl %cr4, %eax
    orl $0x620, %eax             # PAE, OSFXSR and OSXMMEXCPT
    movl %eax, %cr4
    movl $0x1000, %eax
    movl %eax, %cr3
    movl $0xc0000080, %ecx       # EFER.LME
    rdmsr
    orl $0x100, %eax
    wrmsr
    movl %cr0, %eax
    andl $0xfffffff3, %eax       # clear EM and TS
    orl $0x80000022, %eax        # PG, NE and MP
    movl %eax, %cr0
    ljmpl $0x18, $long_start

.code64
long_start:
    leaq __stack_top(%rip), %rsp
    xorl %ebp, %ebp
    fninit
    ldmxcsr default_mxcsr(%rip)
    leaq __bss_start(%rip), %rdi
    leaq __bss_end(%rip), %rcx
    subq %rdi, %rcx
    xorl %eax, %eax
    rep stosb
    call bloody_os_main
    jmp cpu_stop

.include "arch/machine.inc"

.section .rodata,"a",@progbits
.balign 4
default_mxcsr: .long 0x1f80
empty_idt:     .word 0
               .quad 0
.section .note.GNU-stack,"",@progbits
