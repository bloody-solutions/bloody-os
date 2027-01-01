# Freestanding System V memory intrinsics emitted by LLVM.
.code64
.section .text,"ax",@progbits
.globl memset
memset:
    movq %rdi, %r8
    movl %esi, %eax
    movq %rdx, %rcx
    rep stosb
    movq %r8, %rax
    ret

.globl memmove
memmove:
    # Unsigned subtraction also takes the forward path for dst < src.
    movq %rdi, %rax
    subq %rsi, %rax
    cmpq %rdx, %rax
    jae memcpy
    movq %rdi, %rax
    movq %rdx, %rcx
    leaq -1(%rdi,%rdx), %rdi
    leaq -1(%rsi,%rdx), %rsi
    std
    rep movsb
    cld
    ret

.globl memcpy
memcpy:
    movq %rdi, %rax
    movq %rdx, %rcx
    rep movsb
    ret

# Known Blood runtime checks. Never return into a failed operation or
# rely on the kernel console's state while reporting the fault.
.globl __blood_trap_bounds
.globl __blood_trap_bounds_check
.globl __blood_trap_assertion_failed
.globl __blood_trap_overflow_among
.globl __blood_trap_integer_overflow
.globl __blood_trap_divide_by_zero
.globl __blood_trap_division_by_zero
__blood_trap_bounds:
__blood_trap_bounds_check:
__blood_trap_assertion_failed:
__blood_trap_overflow_among:
__blood_trap_integer_overflow:
__blood_trap_divide_by_zero:
__blood_trap_division_by_zero:
    cli
    cld
    movl $0xb8000, %edi
    movw $0x4f20, %ax
    movl $80, %ecx
    rep stosw
    movl $0xb8000, %edi
    leaq panic_text(%rip), %rsi
1:
    lodsb
    cmpb $13, %al
    je 2f
    stosw
    jmp 1b

2:
    leaq panic_text(%rip), %rsi
3:
    cmpb $0, (%rsi)
    je cpu_stop
    movw $0x3fd, %dx
    movl $65536, %ecx
4:
    inb %dx, %al
    testb $0x20, %al
    jnz 5f
    pause
    loop 4b
    jmp cpu_stop
5:
    movw $0x3f8, %dx
    lodsb
    outb %al, %dx
    jmp 3b

.section .rodata,"a",@progbits
panic_text: .asciz "Bloody OS halted after a Blood runtime check failed.\r\n"
.section .note.GNU-stack,"",@progbits
