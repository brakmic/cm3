"""Create original Workbench icons for the CM3 test disks.

The icon images are drawn from the pixel rows below. No Workbench icon files
or artwork are used as input.
"""

from __future__ import annotations

import argparse
import struct
from pathlib import Path


WIDTH = 28
HEIGHT = 15
PIXELS = (
    "1111111111111111111111111111",
    "1000000000000000000000000001",
    "1000000000000000000000000001",
    "1000220002200022220000000001",
    "1000222022200220002000000001",
    "1000222222200000002000000001",
    "1000220202200002220000000001",
    "1000220002200000002000000001",
    "1000220002200220002000000001",
    "1000220002200022220000000001",
    "1000000000000000000000000001",
    "1000000000000000000000000001",
    "1000000000000000000000000001",
    "1000000000000000000000000001",
    "1111111111111111111111111111",
)


def icon_bitmap() -> bytes:
    if len(PIXELS) != HEIGHT or any(len(row) != WIDTH for row in PIXELS):
        raise ValueError("The icon dimensions do not match the pixel rows")

    planes = bytearray()
    for plane in (0, 1):
        for row in PIXELS:
            for start in (0, 16):
                word = 0
                for column in range(start, min(start + 16, WIDTH)):
                    if int(row[column]) & (1 << plane):
                        word |= 1 << (15 - (column - start))
                planes.extend(struct.pack(">H", word))
    return bytes(planes)


def make_icon(*, project: bool, test_tool_type: bool) -> bytes:
    header = bytearray(78)
    struct.pack_into(">HH", header, 0, 0xE310, 1)

    # DiskObject contains a Gadget. Its render pointer is a presence marker.
    struct.pack_into(">hhhh", header, 8, 0, 0, WIDTH, HEIGHT + 1)
    struct.pack_into(">HHH", header, 16, 5, 3, 1)
    struct.pack_into(">I", header, 22, 1)
    header[48] = 4 if project else 3
    struct.pack_into(">I", header, 50, 1 if project else 0)
    struct.pack_into(">I", header, 54, 1 if test_tool_type else 0)
    struct.pack_into(">ii", header, 58, 170 if project else 100, 20)
    struct.pack_into(">I", header, 74, 32768)

    image = bytearray(20)
    struct.pack_into(">hhHHH", image, 0, 0, 0, WIDTH, HEIGHT, 2)
    struct.pack_into(">I", image, 10, 1)
    image[14] = 3

    result = header + image + icon_bitmap()
    if project:
        default_tool = b"CM3IconTest:CM3IconTest\0"
        result.extend(struct.pack(">I", len(default_tool)))
        result.extend(default_tool)
    if test_tool_type:
        tool_type = b"CM3_TEST=workbench\0"
        result.extend(struct.pack(">II", 8, len(tool_type)))
        result.extend(tool_type)
    return bytes(result)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)

    icons = {
        "cm3-tool.info": make_icon(project=False, test_tool_type=False),
        "cm3-tool-test.info": make_icon(project=False, test_tool_type=True),
        "cm3-project.info": make_icon(project=True, test_tool_type=False),
    }
    for name, content in icons.items():
        (args.output / name).write_bytes(content)


if __name__ == "__main__":
    main()
