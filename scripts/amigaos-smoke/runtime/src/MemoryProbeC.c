// The Amiga NDK and m3core.h give TEXT and BOOL different meanings.
#define TEXT M3_AMIGA_NDK_TEXT
#define BOOL M3_AMIGA_NDK_BOOL
#include <exec/memory.h>
#include <proto/exec.h>
#undef BOOL
#undef TEXT

#ifndef INCLUDED_M3CORE_H
#include "m3core.h"
#endif

#include <stdio.h>

void MemoryProbeC__Report(INTEGER stage)
{
    ULONG freeBytes = AvailMem(MEMF_PUBLIC);
    ULONG largestBlock = AvailMem(MEMF_PUBLIC | MEMF_LARGEST);

    printf("CM3 Amiga memory stage %ld free=%lu largest=%lu\n",
           (long)stage, (unsigned long)freeBytes, (unsigned long)largestBlock);
    fflush(stdout);
}
