# Single CPU, ring 0. Kernel code must be compiled without a red zone.
.code64
.section .text,"ax",@progbits
.equ TIMER_VECTOR, 0x20
.equ PIT_RELOAD, 11932             # 1,193,182 Hz / 11,932 is about 100 Hz

# Leave an I/O cycle between writes to the legacy interrupt controllers.
.macro pic_write port, value
    movb $\value, %al
    outb %al, $\port
    outb %al, $0x80
.endm

.globl timer_init
timer_init:
    cli
    movq $0, ticks(%rip)
    leaq idt(%rip), %rdi
    xorl %ecx, %ecx
1:
    leaq fault(%rip), %rax
    cmpl $TIMER_VECTOR, %ecx
    jne 2f
    leaq tick(%rip), %rax
2:
    movw %ax, 0(%rdi)
    movw %cs, 2(%rdi)
    movw $0x8e00, 4(%rdi)          # Present 64-bit interrupt gate, no IST
    shrq $16, %rax
    movw %ax, 6(%rdi)
    shrq $16, %rax
    movl %eax, 8(%rdi)
    movl $0, 12(%rdi)
    addq $16, %rdi
    incl %ecx
    cmpl $256, %ecx
    jb 1b
    lidt idtr(%rip)

    pic_write 0x20, 0x11           # ICW1, cascaded controllers with ICW4
    pic_write 0xa0, 0x11
    pic_write 0x21, TIMER_VECTOR   # IRQ 0..7 at 32..39
    pic_write 0xa1, 0x28           # IRQ 8..15 at 40..47
    pic_write 0x21, 0x04           # Slave on IRQ2
    pic_write 0xa1, 0x02
    pic_write 0x21, 0x01           # 8086 mode, explicit EOI
    pic_write 0xa1, 0x01
    pic_write 0xa1, 0xff
    pic_write 0x21, 0xff

    movb $0x34, %al                # PIT channel 0, low/high bytes, rate generator
    outb %al, $0x43
    movw $PIT_RELOAD, %ax
    outb %al, $0x40
    movb %ah, %al
    outb %al, $0x40
    pic_write 0x21, 0xfe           # IRQ0 only. PS/2 and COM1 stay polled.
    sti
    ret

tick:
    pushq %rax
    incq ticks(%rip)
    movb $0x20, %al
    outb %al, $0x20
    popq %rax
    iretq

.globl timer_ticks
timer_ticks:
    movq ticks(%rip), %rax
    ret

.globl timer_wait
timer_wait:
    hlt
    ret

# Never return through a potentially corrupt exception frame. Bound the
# transmit wait so the CPU still halts when there is no serial console.
fault:
    cli
    cld
    leaq fault_message(%rip), %rsi
1:
    cmpb $0, (%rsi)
    je cpu_stop
    movw $0x3fd, %dx
    movl $65536, %ecx
2:
    inb %dx, %al
    testb $0x20, %al
    jnz 3f
    pause
    loop 2b
    jmp cpu_stop
3:
    movw $0x3f8, %dx
    lodsb
    outb %al, %dx
    jmp 1b

.section .rodata,"a",@progbits
idtr:
    .word 256 * 16 - 1
    .quad idt
fault_message: .asciz "Bloody OS halted after a CPU fault.\r\n"

.section .bss,"aw",@nobits
.balign 16
idt:   .skip 256 * 16
ticks: .skip 8
.section .note.GNU-stack,"",@progbits
