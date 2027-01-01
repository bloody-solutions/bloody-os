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
