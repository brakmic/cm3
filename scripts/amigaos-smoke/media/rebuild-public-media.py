"""Repack the current ADFs without licensed Workbench file payloads.

This rewrites each image from its visible files into a fresh filesystem.
Repacking also clears deleted files from free blocks in the original images.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path


def run_xdf(xdf_tool: Path, image: Path, *arguments: str) -> str:
    result = subprocess.run(
        [str(xdf_tool), str(image), *map(str, arguments)],
        check=True,
        capture_output=True,
        text=True,
    )
    return result.stdout


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest().upper()


def repack_image(
    xdf_tool: Path, image: Path, icon_directory: Path, icon_mode: str | None
) -> None:
    with tempfile.TemporaryDirectory(prefix="cm3-adf-repack-") as temporary_name:
        temporary = Path(temporary_name).resolve()
        if temporary.parent != Path(tempfile.gettempdir()).resolve():
            raise RuntimeError("The temporary directory is outside the system temp root")

        run_xdf(xdf_tool, image, "unpack", temporary)
        volumes = [path for path in temporary.iterdir() if path.is_dir()]
        if len(volumes) != 1:
            raise RuntimeError(f"Expected one volume in {image.name}")
        volume = volumes[0]

        libraries = volume / "libs"
        if libraries.is_dir():
            for library in libraries.iterdir():
                if library.name.lower().startswith("mathieee") and library.suffix.lower() == ".library":
                    library.unlink()
            if not any(libraries.iterdir()):
                libraries.rmdir()

        disk_icon = volume / "Disk.info"
        if disk_icon.exists():
            disk_icon.unlink()
        hidden_info = volume / ".info"
        if hidden_info.exists():
            hidden_info.unlink()

        tool_icon = volume / "CM3IconTest.info"
        if tool_icon.exists():
            template = "cm3-tool-test.info" if icon_mode == "test" else "cm3-tool.info"
            tool_icon.write_bytes((icon_directory / template).read_bytes())

        project_icon = volume / "CM3Project.info"
        if project_icon.exists():
            project_icon.write_bytes((icon_directory / "cm3-project.info").read_bytes())

        unexpected_icons = [
            path for path in volume.rglob("*.info")
            if path.name not in {"CM3IconTest.info", "CM3Project.info"}
        ]
        if unexpected_icons:
            raise RuntimeError(f"Unexpected icon in {image.name}: {unexpected_icons}")

        rebuilt = temporary / "rebuilt.adf"
        run_xdf(xdf_tool, rebuilt, "pack", volume)
        if rebuilt.stat().st_size != image.stat().st_size:
            raise RuntimeError(f"Repacked ADF size changed: {image.name}")
        listing = run_xdf(xdf_tool, rebuilt, "list")
        if "Disk.info" in listing or ".library" in listing.lower() or ".device" in listing.lower():
            raise RuntimeError(f"Restricted file remains in {image.name}")
        if "Filesystem is clean" not in run_xdf(xdf_tool, rebuilt, "fsck"):
            raise RuntimeError(f"Filesystem check failed for {image.name}")
        image.write_bytes(rebuilt.read_bytes())


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--xdf-tool", required=True, type=Path)
    args = parser.parse_args()

    media_directory = Path(__file__).resolve().parent
    repository_root = media_directory.parents[2]
    manifest_path = media_directory / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8-sig"))
    for entry in manifest["Images"]:
        if entry["Role"] != "current":
            continue
        image = (repository_root / entry["Path"]).resolve()
        if not image.is_relative_to(media_directory):
            raise RuntimeError(f"Image is outside the media directory: {image}")
        repack_image(
            args.xdf_tool,
            image,
            media_directory / "icons",
            entry.get("ToolIconMode"),
        )
        entry["SHA256"] = sha256(image)
        entry["Size"] = image.stat().st_size
        entry["Repacked"] = True
        manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
        print(f"Repacked {entry['Path']}")


if __name__ == "__main__":
    main()
