# CM3 Amiga test disks

This directory contains ADF disks made for the CM3 AmigaOS port. They hold
test programs, small project data files, and AmigaDOS launch scripts. They do
not provide a bootable Workbench installation. A developer supplies licensed
Workbench media and Kickstart ROMs separately.

The [port status](../../../docs/notes/amigaos-m68k-port-status.md#ndk-distribution-boundary)
records the NDK dependency and the rule against distributing SDK files.

`current/` contains the disks used by the current automated tests. Earlier
diagnostic disks live in the separate
[CM3 Amiga test media repository](https://github.com/brakmic/cm3-amiga-test-media).
The local `archive/` directory remains usable when it contains older disks,
but Git ignores it. The `manifest.json` file lists each image, its role,
group, size, and SHA-256 hash.

| Group | Purpose |
| --- | --- |
| `runtime` | Startup, memory, and basic runtime probes |
| `files-process` | DOS, libm3 file, standard input and output, process status |
| `audio-math` | Audio and floating point probes |
| `graphics-input` | Intuition, graphics, keyboard, and mouse probes |
| `workbench` | Icon launch, project files, and viewer probes |

From a PowerShell prompt at the CM3 repository root, clone the archive once:

```powershell
git clone https://github.com/brakmic/cm3-amiga-test-media.git ../cm3-amiga-test-media
```

Select and verify disks from the same directory:

```powershell
& ./scripts/amigaos-smoke/media/select-media.ps1 -Role current
& ./scripts/amigaos-smoke/media/select-media.ps1 -Role archive -Group workbench -ArchiveRoot ../cm3-amiga-test-media
& ./scripts/amigaos-smoke/media/select-media.ps1 -Name '*dos-rename*' -AsPath -VerifyHash
```

The final command gives a local path suitable for DF1. `-VerifyHash` checks
the selected file against the manifest before returning it.

## Licensed files and icon artwork

Some source test disks had `mathieee` library files copied from an installed
AmigaOS system. Those files were excluded from the published copies. The
manifest records their names in `RemovedLicensedLibraryFiles`. Tests that
need these libraries rely on the developer's Workbench installation or on
the developer adding a licensed copy to a private test disk. Do not copy an
installed Workbench drive into this directory.

The Workbench `.info` files on these disks use original CM3 pixel art from
`generate-icons.py`. The old `Disk.info` files were removed. Workbench can
show a disk icon without a bundled disk icon file. `rebuild-public-media.py`
unpacks each current ADF, removes the licensed library and old icon files,
and packs a fresh image. Repacking clears content that an earlier delete may
have left in free blocks. The script updates current manifest hashes after
rebuilding. The historical collection has its own verifier.

To regenerate the icon templates, run the generator with Python 3:

```powershell
python ./scripts/amigaos-smoke/media/generate-icons.py ./scripts/amigaos-smoke/media/icons
```

The headless test entry point is [documented here](../headless/README.md).
