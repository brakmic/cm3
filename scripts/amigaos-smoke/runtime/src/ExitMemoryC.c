#include <exec/memory.h>
#include <proto/exec.h>
#include <stdio.h>
#include <stdlib.h>

extern void *RTOS__GetMemory(long size);
extern void RTOS__FreeMemory(void *address, long size);

static ULONG availableBeforeAllocation;

static void CheckMemoryAfterCleanup(void)
{
    ULONG availableAfterCleanup = AvailMem(MEMF_ANY);

    if (availableAfterCleanup + 4096 < availableBeforeAllocation)
        puts("CM3 Amiga exit memory failed");
    else
        puts("CM3 Amiga exit memory passed");
}

int main(void)
{
    void *firstBlock;
    void *secondBlock;
    void *thirdBlock;

    /* This callback runs after the allocator's exit callback. */
    if (atexit(CheckMemoryAfterCleanup) != 0)
        return 1;

    availableBeforeAllocation = AvailMem(MEMF_ANY);
    firstBlock = RTOS__GetMemory(256 * 1024);
    secondBlock = RTOS__GetMemory(128 * 1024);
    thirdBlock = RTOS__GetMemory(64 * 1024);
    if (firstBlock == NULL || secondBlock == NULL || thirdBlock == NULL)
    {
        puts("CM3 Amiga exit memory could not allocate test blocks");
        return 1;
    }

    RTOS__FreeMemory(secondBlock, 128 * 1024);
    RTOS__FreeMemory(thirdBlock, 64 * 1024);
    return 0;
}
