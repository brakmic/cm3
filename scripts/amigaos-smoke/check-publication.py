"""Check staged Amiga port files before making a public commit.

Pass private names or other local markers with --private-pattern. Do not put
those markers in this file. The check reads staged blobs rather than relying
on the working copy of a text file.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path


GENERAL_PATTERNS = {
    "absolute Windows path": re.compile(rb"(?<![A-Za-z0-9])[A-Za-z]:[\\/]"),
    "user home path": re.compile(rb"/(?:home|Users)/[^/\s]+/"),
    "WSL drive path": re.compile(rb"/mnt/[a-z]/"),
    "host device ID": re.compile(
        rb"(?:H" rb"ID#|V" rb"ID_[0-9A-Fa-f]|P" rb"ID_[0-9A-Fa-f])"
    ),
    "host app data path": re.compile(
        rb"(?:App" rb"Data|One" rb"Drive|tor" rb"rents)[\\/]", re.I
    ),
    "email address": re.compile(
        rb"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,6}\b"
    ),
}

NDK_DIRECTORIES = {
    "ndk",
    "ndk3.2",
    "ndk-include",
    "ndk13-include",
    "include_h",
    "include_i",
}
NDK_LIBRARY_NAMES = {
    "amiga.lib",
    "small.lib",
    "debug.lib",
    "ddebug.lib",
    "libamiga.a",
    "libstubs.a",
}


def is_ndk_payload(path: Path) -> bool:
    parts = [part.casefold() for part in path.parts]
    name = path.name.casefold()
    suffix = path.suffix.casefold()
    return (
        any(part in NDK_DIRECTORIES for part in parts[:-1])
        or name in NDK_LIBRARY_NAMES
        or suffix in {".sfd", ".fd"}
        or (name.startswith("ndk") and suffix in {".lha", ".zip"})
    )


def git(root: Path, *arguments: str) -> bytes:
    return subprocess.check_output(["git", "-C", str(root), *arguments])


def staged_files(root: Path) -> dict[str, str]:
    paths = {
        value.decode("utf-8")
        for value in git(root, "diff", "--cached", "--name-only", "-z").split(b"\0")
        if value
    }
    records: dict[str, str] = {}
    for record in git(root, "ls-files", "--stage", "-z").split(b"\0"):
        if not record:
            continue
        metadata, raw_path = record.split(b"\t", 1)
        path = raw_path.decode("utf-8")
        if path in paths:
            mode, object_id, stage = metadata.decode("ascii").split()
            if stage != "0" or mode == "160000":
                raise RuntimeError(f"Unsupported staged entry: {path}")
            records[path] = object_id
    deleted = paths - records.keys()
    archive_prefix = "scripts/amigaos-smoke/media/archive/"
    if any(not path.startswith(archive_prefix) for path in deleted):
        raise RuntimeError("Staged deletions or unmerged paths need separate review")
    return records


def check_adf(xdf_tool: Path, path: Path) -> list[str]:
    listing = subprocess.run(
        [str(xdf_tool), str(path), "list"],
        capture_output=True,
        text=True,
    )
    if listing.returncode != 0:
        return ["ADF cannot be listed"]
    issues = []
    if re.search(r"(?im)^\s+\S+\.(?:library|device)\s", listing.stdout):
        issues.append("external library or device in ADF")
    if re.search(r"(?im)^\s+(?:Disk\.info|\.info)\s", listing.stdout):
        issues.append("unreviewed Workbench icon data in ADF")
    return issues


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--xdf-tool", type=Path)
    parser.add_argument("--private-pattern", action="append", default=[])
    args = parser.parse_args()

    root = Path(__file__).resolve().parents[2]
    records = staged_files(root)
    if not records:
        print("No staged files to check")
        return 1

    patterns = dict(GENERAL_PATTERNS)
    for index, pattern in enumerate(args.private_pattern, start=1):
        patterns[f"private marker {index}"] = re.compile(pattern.encode(), re.I)

    errors = []
    staged_data = {}
    for relative_path in records:
        path = root / relative_path
        content = git(root, "show", f":{relative_path}")
        staged_data[relative_path] = content
        binary = path.suffix.lower() in {".adf", ".info"}
        haystacks = re.findall(rb"[\x20-\x7e]{8,}", content) if binary else [content]
        for label, pattern in patterns.items():
            if any(pattern.search(value) for value in haystacks):
                errors.append((relative_path, label))

        suffix = path.suffix.lower()
        if is_ndk_payload(Path(relative_path)):
            errors.append((relative_path, "NDK file or generated SDK library"))
        if suffix == ".rom" or path.name.lower().startswith("workbench") and suffix == ".adf":
            errors.append((relative_path, "licensed OS media candidate"))
        if suffix == ".adf":
            if content != path.read_bytes():
                errors.append((relative_path, "working ADF differs from staged blob"))
            elif args.xdf_tool is None:
                errors.append((relative_path, "ADF inventory tool was not supplied"))
            else:
                for issue in check_adf(args.xdf_tool, path):
                    errors.append((relative_path, issue))

    manifest_path = "scripts/amigaos-smoke/media/manifest.json"
    if manifest_path in staged_data:
        manifest = json.loads(staged_data[manifest_path].decode("utf-8-sig"))
        for entry in manifest["Images"]:
            path = entry["Path"]
            if entry["Role"] == "archive":
                if path in staged_data:
                    errors.append((path, "archive ADF belongs in the separate media repository"))
                continue
            if path not in staged_data:
                errors.append((path, "manifest image is not staged with its manifest"))
                continue
            actual_hash = hashlib.sha256(staged_data[path]).hexdigest().upper()
            if actual_hash != entry["SHA256"]:
                errors.append((path, "manifest SHA-256 mismatch"))

    for path, issue in errors:
        print(f"FAIL {path}: {issue}")
    if errors:
        print(f"Publication check failed with {len(errors)} issue(s)")
        return 1
    print(f"Publication check passed for {len(records)} staged file(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
