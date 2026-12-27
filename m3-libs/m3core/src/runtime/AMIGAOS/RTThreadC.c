#ifndef INCLUDED_M3CORE_H
#include "m3core.h"
#endif

enum { RegisterSaveBytes = 64 * sizeof(ADDRESS) };
_Static_assert(sizeof(jmp_buf) <= RegisterSaveBytes,
               "The Modula-3 register buffer is too small");

#ifdef __cplusplus
extern "C" {
#endif

extern void __stkinit(void);
extern void* __SaveSP;

// Libnix replaces a small Shell stack before main when these symbols exist.
unsigned long __stack = 64UL * 1024;
void* __stkinit_ref = (void*)&__stkinit;

ADDRESS RTThreadAmigaC__StackUpper(void)
{
    // Libnix records the program's entry stack pointer here.
    // Kickstart 1.3 can leave tc_SPUpper below the program's active stack.
    return (ADDRESS)__SaveSP;
}

void RTThreadAmigaC__SaveRegisters(ADDRESS storage)
{
    jmp_buf registers;
    memset(storage, 0, RegisterSaveBytes);
    (void)setjmp(registers);
    memcpy(storage, registers, sizeof(registers));
}

#ifdef __cplusplus
}
#endif
