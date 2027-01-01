    movb drive, %dl
    movw $0x55aa, %bx
    movb $0x41, %ah
    int $0x13
    jc disk_error
    cmpw $0xaa55, %bx
    jne disk_error
    testw $1, %cx
    jz disk_error

    # Eight 32 KiB reads avoid crossing a 64 KiB DMA boundary.
read_chunk:
    movw $64, blocks
    movw $packet, %si
    movb drive, %dl
    movb $0x42, %ah
    int $0x13
    jc disk_error
    addw $64, sector
    addw $0x800, segment
    cmpw $0x5000, segment
    jb read_chunk

    # Record the sum of usable E820 bytes at 0x518. A zero sum means
    # unavailable. The 24-byte record at 0x500 is reused on every pass.
    xorw %ax, %ax
    movw %ax, %es
    xorl %ebx, %ebx
    movl %ebx, 0x518
    movl %ebx, 0x51c
memory_map:
    movw $0x500, %di
    movl $1, 0x514
    movl $0xe820, %eax
    movl $0x534d4150, %edx
    movl $24, %ecx
    int $0x15
    jc enter_kernel
    cmpl $0x534d4150, %eax
    jne enter_kernel
    cmpl $20, %ecx
    jb enter_kernel
    cmpl $1, 0x510
    jne next_record
    cmpl $24, %ecx
    jb add_range
    testb $1, 0x514
    jz next_record
add_range:
    movl 0x508, %eax
    movl 0x50c, %edx
    addl %eax, 0x518
    adcl %edx, 0x51c
next_record:
    testl %ebx, %ebx
    jnz memory_map
