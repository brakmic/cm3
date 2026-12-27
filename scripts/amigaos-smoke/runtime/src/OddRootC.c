#ifndef INCLUDED_M3CORE_H
#include "m3core.h"
#endif

#include <stddef.h>
#include <stdint.h>

ADDRESS OddRoot__Create(void);
void OddRoot__Observe(ADDRESS reference);
void RTCollector__Collect(void);

typedef struct __attribute__((aligned(4))) OddStackRoot {
    uint16_t marker;
    ADDRESS reference;
} OddStackRoot;

_Static_assert(offsetof(OddStackRoot, reference) == 2,
               "The test root must sit two bytes after a four-byte boundary");

__attribute__((noinline))
static void CollectAndObserve(volatile OddStackRoot* root)
{
    volatile uintptr_t stackNoise[256];

    // Replace stack contents left by the object factory before collection.
    for (size_t index = 0; index < 256; ++index) {
        stackNoise[index] = index;
    }

    RTCollector__Collect();
    OddRoot__Observe(root->reference);
}

void OddRootC__Check(void)
{
    volatile OddStackRoot root;
    root.marker = 0x5A5A;
    root.reference = OddRoot__Create();
    CollectAndObserve(&root);
}
