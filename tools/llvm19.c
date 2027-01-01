// Optional host-only LLVM 19 driver for a machine with libLLVM but no Clang.
// Compiled with a system C compiler. None of this code goes into the guest.
#include <stdio.h>
typedef void *Ref;
void LLVMInitializeX86TargetInfo(void);
void LLVMInitializeX86Target(void);
void LLVMInitializeX86TargetMC(void);
void LLVMInitializeX86AsmPrinter(void);
void LLVMInitializeX86AsmParser(void);
Ref LLVMContextCreate(void);
int LLVMCreateMemoryBufferWithContentsOfFile(const char *, Ref *, char **);
int LLVMParseIRInContext(Ref, Ref, Ref *, char **);
const char *LLVMGetTarget(Ref);
int LLVMGetTargetFromTriple(const char *, Ref *, char **);
Ref LLVMCreateTargetMachine(Ref, const char *, const char *, const char *, int, int, int);
int LLVMTargetMachineEmitToFile(Ref, Ref, char *, int, char **);
int LLVMVerifyModule(Ref, int, char **);
Ref LLVMCreatePassBuilderOptions(void);
Ref LLVMRunPasses(Ref, const char *, Ref, Ref);
char *LLVMGetErrorMessage(Ref);

int main(int argc, char **argv) {
    if (argc != 3) {
        fputs("Usage: llvm19 input.ll output.o\n", stderr);
        return 2;
    }
    LLVMInitializeX86TargetInfo();
    LLVMInitializeX86Target();
    LLVMInitializeX86TargetMC();
    LLVMInitializeX86AsmPrinter();
    LLVMInitializeX86AsmParser();

    Ref ctx = LLVMContextCreate(), buf, module, target;
    char *message = NULL;
    if (LLVMCreateMemoryBufferWithContentsOfFile(argv[1], &buf, &message) ||
        LLVMParseIRInContext(ctx, buf, &module, &message) ||
        LLVMVerifyModule(module, 2, &message)) goto error;
    const char *triple = LLVMGetTarget(module);
    if (!*triple) triple = "x86_64-unknown-linux-gnu";
    if (LLVMGetTargetFromTriple(triple, &target, &message)) goto error;
    // LLVMCodeGenLevelDefault, LLVMRelocPIC and LLVMCodeModelDefault.
    Ref machine = LLVMCreateTargetMachine(target, triple, "x86-64", "", 2, 2, 0);
    if (!machine) return 1;
#ifdef FREESTANDING
    Ref failure = LLVMRunPasses(module, "default<O2>", machine, LLVMCreatePassBuilderOptions());
    if (failure) {
        message = LLVMGetErrorMessage(failure);
        goto error;
    }
#endif
    if (LLVMTargetMachineEmitToFile(machine, module, argv[2], 1, &message)) goto error;
    return 0;
error:
    fprintf(stderr, "%s\n", message ? message : "LLVM compilation failed.");
    return 1;
}
