# AmigaOS smoke tests without a desktop window

These scripts run CM3 Amiga programs in a no-window WinUAE build under WSL.
They copy every input disk and installed Workbench directory into a private
run directory before changing guest startup files. A completed run keeps its
configuration, guest output, hashes, and emulator log in that directory.

The repository includes CM3 program ADFs in [the media directory](../media/README.md).
It does not include Kickstart ROMs, Workbench disks, or an installed Workbench
drive. Each developer supplies those files under their own license.

## Prepare WinUAE

The runners check for WinUAE source commit
`877cde8bb3df2c141b5c0847f40da7ca04b30189`. They also check the CMake
cache for a build without Qt and with the selected SDL3 setting. The null
video variant cannot open a desktop window. The [WinUAE Unix build guide](https://github.com/tonioni/WinUAE/blob/877cde8bb3df2c141b5c0847f40da7ca04b30189/README_unix.md)
describes its build requirements.

In WSL, install the build dependencies required by that guide. Then build the
null video variant:

```bash
git clone https://github.com/tonioni/WinUAE.git "$HOME/winuae"
git -C "$HOME/winuae" checkout 877cde8bb3df2c141b5c0847f40da7ca04b30189
cmake -S "$HOME/winuae" -B "$HOME/winuae-build" \
  -DWINUAE_UNIX_WITH_SDL3=OFF \
  -DWINUAE_UNIX_WITH_QT_UI=OFF \
  -DWINUAE_UNIX_WITH_INTEGRATED_QT_UI=OFF
cmake --build "$HOME/winuae-build" --target winuae_unix
```

For the audio playback test, use a second WinUAE build with SDL3 enabled and
pass `-EmulatorVariant dummy-audio`. The runner checks that the binary links
to SDL3 and that dummy audio initialized. The null video default skips the
audio playback case.

## Run against a developer-supplied Workbench drive

Set these variables in PowerShell. Change the example locations to where you
installed your licensed files. The drive must contain `S/Startup-sequence`
and `Prefs/Env-Archive/Versions/Release`.

```powershell
$env:CM3_WB32_SYSTEM = Join-Path $HOME 'Amiga/Workbench32/system'
$env:CM3_WB32_ROM = Join-Path $HOME 'Amiga/ROMs/Kickstart32.rom'
$env:CM3_WINUAE_SOURCE_LINUX = (wsl.exe --exec sh -lc 'printf %s "$HOME/winuae"').Trim()
$env:CM3_WINUAE_BUILD_LINUX = (wsl.exe --exec sh -lc 'printf %s "$HOME/winuae-build"').Trim()
& ./scripts/amigaos-smoke/headless/run-optional-wb32.ps1
```

The optional runner prints `SKIP` and returns when the installed drive or ROM
is absent. When both are present, it checks the Workbench release marker,
selects the matching Kickstart version, and runs the current ADF matrix by
launching each program directly from DF1. A
missing WinUAE build or an unexpected Workbench release is an error. This
keeps a test configuration error visible once licensed media is supplied.

Use `-Only` to focus on named cases, such as `dos-rename`, `libm3-stdin`, or
`process-exit-status`:

```powershell
& ./scripts/amigaos-smoke/headless/run-optional-wb32.ps1 -Only dos-rename
```

The current matrix tests runtime startup, memory, DOS rename, file time,
double math, audio channel allocation, libm3 input and output, file handle
status, exit flush, unsupported process operations, and process exit status.
GUI cases are listed in `run-installed-adf-matrix.ps1` but are selected only
with `-Only`. They need separate input automation and are not part of the
unattended default set.

## Other Workbench versions

`wb13.uae.in`, `wb204.uae.in`, and `wb31.uae.in` contain portable profile
templates. `run-os-version-matrix.ps1` and `run-libm3-file-matrix.ps1` build
programs and run them against developer-supplied Workbench disks and ROMs.
Those older build matrices currently expect a cross-toolchain directory with
`windows/amiga-gcc`, `windows/amitools-venv`, and `emulator/test-media`.
Their inputs are not included in this repository. The packaged ADF tests
above do not require that directory.

## How the no-window run works

The PowerShell runner creates a copy of the drive, appends a short guest
command sequence to `S/User-Startup`, and writes a temporary UAE profile with
absolute paths generated at runtime. `run-output-wsl.sh` starts the verified
WinUAE build with `use_gui=no`, clears display access, waits for a guest
completion marker, and checks guest output. A timeout or missing marker is a
failure. The script stops only the emulator process it started.

The profile templates do not contain host device IDs. The generated profiles
and result manifests remain under the local run directory and are ignored by
Git. Do not publish a generated profile or a copied installed drive.
