# BIOS hard disk boot sector. Link at 0x7c00, then place the flat kernel
# at LBA 1 and pad the image through LBA 512. Requires INT 13h extensions.
.code16
.section .text
.globl _start
_start:
    cli
    xorw %ax, %ax
    movw %ax, %ss
    movw $0x7c00, %sp
    movw %ax, %ds
    movw %ax, %es
    cld
    movb %dl, drive
    sti
    movw $3, %ax                 # 80 by 25 colour text
    int $0x10

    movl $0x80000000, %eax
    cpuid
    cmpl $0x80000001, %eax
    jb cpu_error
    movl $0x80000001, %eax
    cpuid
    btl $29, %edx                # long mode
    jnc cpu_error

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

enter_kernel:
    cli
    inb $0x92, %al               # Fast A20, keep the reset bit clear
    orb $2, %al
    andb $0xfe, %al
    outb %al, $0x92
    lgdt gdt_pointer
    movl %cr0, %eax
    orl $1, %eax
    movl %eax, %cr0
    ljmpl $0x08, $0x10000

cpu_error:
    movw $cpu_message, %si
    jmp print_error
disk_error:
    movw $disk_message, %si
print_error:
    cld
    lodsb
    testb %al, %al
    jz stopped
    movw $7, %bx
    movb $0x0e, %ah
    int $0x10
    jmp print_error
stopped:
    cli
    hlt
    jmp stopped

drive:        .byte 0
cpu_message:  .asciz "Bloody OS needs an x86-64 CPU"
disk_message: .asciz "Bloody OS disk read failed"

.balign 4
packet:       .byte 16, 0
blocks:       .word 64
              .word 0
segment:      .word 0x1000
sector:       .quad 1

.balign 8
gdt:
    .quad 0
    .quad 0x00cf9a000000ffff     # 0x08 32-bit code
    .quad 0x00cf92000000ffff     # 0x10 data
    .quad 0x00af9a000000ffff     # 0x18 64-bit code
gdt_pointer:
    .word gdt_pointer - gdt - 1
    .long gdt

.org 510
.word 0xaa55
.section .note.GNU-stack,"",@progbits
