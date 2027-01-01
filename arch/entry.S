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

.section .text,"ax",@progbits
# System V AMD64 functions. Only the low bits of narrow parameters are defined.
.globl port_in
port_in:
    movw %di, %dx
    xorl %eax, %eax
    inb %dx, %al
    ret

.globl port_out
port_out:
    movw %di, %dx
    movb %sil, %al
    outb %al, %dx
    ret

.globl vga_put
vga_put:
    movzwl %di, %edi
    cmpl $2000, %edi
    jae 1f
    movw %si, 0xb8000(,%rdi,2)
1:
    ret

.globl usable_kib
usable_kib:
    movq 0x518, %rax
    shrq $10, %rax
    ret

.globl cpu_idle
cpu_idle:
    pause
    ret

.globl cpu_stop
cpu_stop:
    cli
1:
    hlt
    jmp 1b

.globl cpu_reset
cpu_reset:
    cli
    movl $65536, %ecx
1:
    inb $0x64, %al
    testb $2, %al
    jz 2f
    pause
    loop 1b
    jmp 3f
2:
    movb $0xfe, %al              # i8042 pulse reset
    outb %al, $0x64
3:
    lidt empty_idt(%rip)         # triple fault if no controller responds
    int3
    jmp cpu_stop

.globl cpu_poweroff
cpu_poweroff:
    movw $0x604, %dx             # QEMU PC ACPI PM1a sleep enable
    movw $0x2000, %ax
    outw %ax, %dx
    jmp cpu_stop

.section .rodata,"a",@progbits
.balign 4
default_mxcsr: .long 0x1f80
empty_idt:     .word 0
               .quad 0
.section .note.GNU-stack,"",@progbits
