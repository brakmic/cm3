// The Amiga NDK and m3core.h give TEXT and BOOL different meanings.
#define TEXT M3_AMIGA_NDK_TEXT
#define BOOL M3_AMIGA_NDK_BOOL
#include <dos/dosextens.h>
#include <exec/memory.h>
#include <proto/exec.h>
#undef BOOL
#undef TEXT

#include <limits.h>
#include <stdlib.h>

#ifndef INCLUDED_M3CORE_H
#include "m3core.h"
#endif

#ifdef __cplusplus
extern "C" {
#endif

INTEGER RTOSAmigaC__HasCLI(void)
{
    struct Process *process;

    if (SysBase == NULL)
        return 0;

    process = (struct Process *)SysBase->ThisTask;
    if (process == NULL)
        return 0;

    // Workbench starts a process without a CLI output stream.
    return process->pr_CLI != 0;
}

typedef struct MemoryBlock
{
    struct MemoryBlock *previous;
    struct MemoryBlock *next;
    ULONG allocationSize;
} MemoryBlock;

// Exec leaves AllocMem blocks allocated when this process exits.
// Track collector blocks so normal C runtime shutdown can release them.
static MemoryBlock *allocatedBlocks;
static int exitCleanupRegistered;

static void ReleaseRemainingMemory(void)
{
    while (allocatedBlocks != NULL)
    {
        MemoryBlock *block = allocatedBlocks;
        allocatedBlocks = block->next;
        FreeMem(block, block->allocationSize);
    }
}

ADDRESS RTOS__GetMemory(INTEGER size)
{
    MemoryBlock *block;
    ULONG allocationSize;

    if (size <= 0 || (ULONG)size > ULONG_MAX - sizeof(MemoryBlock))
        return NULL;

    if (!exitCleanupRegistered)
    {
        if (atexit(ReleaseRemainingMemory) != 0)
            return NULL;

        exitCleanupRegistered = 1;
    }

    allocationSize = (ULONG)size + sizeof(MemoryBlock);
    block = (MemoryBlock *)AllocMem(allocationSize, MEMF_PUBLIC);
    if (block == NULL)
        return NULL;

    block->previous = NULL;
    block->next = allocatedBlocks;
    block->allocationSize = allocationSize;
    if (allocatedBlocks != NULL)
        allocatedBlocks->previous = block;
    allocatedBlocks = block;

    return (ADDRESS)(block + 1);
}

void RTOS__FreeMemory(ADDRESS address, INTEGER size)
{
    MemoryBlock *block;

    if (address == NULL || size <= 0)
        return;

    block = ((MemoryBlock *)address) - 1;
    if (block->previous != NULL)
        block->previous->next = block->next;
    else
        allocatedBlocks = block->next;

    if (block->next != NULL)
        block->next->previous = block->previous;

    FreeMem(block, block->allocationSize);
}

#ifdef __cplusplus
}
#endif
