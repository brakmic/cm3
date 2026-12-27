#ifndef INCLUDED_M3CORE_H
#include "m3core.h"
#endif

#ifdef __cplusplus
extern "C" {
#endif

// The frame-based exception runtime allocates a jump buffer of this size.
extern const INTEGER m3_jmpbuf_size;
const INTEGER m3_jmpbuf_size = sizeof(jmp_buf);

// POSIX defines this in UnixC.c. The Amiga wrappers start with tracing off.
m3core_trace_t m3core_trace;

#ifdef __cplusplus
}
#endif
