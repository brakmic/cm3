# AmigaOS M68K port status

The `M68K_AMIGAOS` target cross-compiles Modula-3 programs on a host machine.
It uses the CM3 C backend and `m68k-amigaos-gcc` for 68000 code with software
floating point and the `nix13` C runtime. It is not a native Amiga compiler.

## Implemented packages

- `m3core` has Amiga runtime, thread, time, floating point, and Unix bridge
  code. The target configuration disables Modula-3 threads.
- `libm3` has Amiga file, path, process, pipe, arithmetic, time, UID, and
  performance support modules.
- `amigaos` exposes Exec, DOS, Intuition, Graphics, Audio, Math, and
  Workbench bindings through small C bridges.

The smoke programs cover basic runtime startup, memory queries, DOS rename,
timestamps, floating point, audio allocation and playback, libm3 files and
standard streams, exit status, Intuition input, graphics windows, and
Workbench tool and project launch.

## Test inputs

The [ADF catalog](../../scripts/amigaos-smoke/media/README.md) includes
current regression disks and grouped historical diagnostics. The
[no-window runner](../../scripts/amigaos-smoke/headless/README.md) uses a
developer-supplied Workbench drive and Kickstart ROM. It skips Workbench 3.2
tests when either licensed input is absent. A supplied Workbench 3.2 or 3.2.1
drive is copied for each run, so the original installation stays intact.

The source repository contains neither licensed operating system media nor a
prebuilt host compiler or cross toolchain. Build and packaging scripts accept
those local inputs at runtime. Generated emulator profiles and test outputs
belong in a local run directory outside Git.

## Current limits

- `Process.Create` and `Pipe.Open` report unsupported operations.
- The target does not provide Modula-3 threads.
- GUI smoke disks still require separate input automation for unattended
  interaction. The default headless matrix runs Shell tests.
- Cross compilation and package assembly still require an external Amiga GCC
  toolchain and a host CM3 installation.

The next work is to expand the OS APIs needed by real applications, improve
reproducible toolchain setup, and add unattended GUI actions to the test
runner.
