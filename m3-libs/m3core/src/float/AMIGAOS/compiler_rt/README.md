# AmigaOS single precision helpers

These files come from LLVM compiler-rt tag `llvmorg-20.1.8`, in
`compiler-rt/lib/builtins`. Their license is Apache-2.0 with the LLVM
exception. See `LICENSE.TXT` in this directory.

The source is unchanged except for one condition in `int_lib.h` that accepts
the AmigaOS target. The target uses compiler-rt's default `fp_mode.c` for
round to nearest arithmetic. These helpers are linked into `m3core` so a
Kickstart 1.3 program can use single precision without loading a later
AmigaOS math library.
