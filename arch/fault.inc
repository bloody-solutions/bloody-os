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
