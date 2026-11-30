"""Prepare a disposable #30 evidence workspace; never read installed user saves.

This collector does not install/launch the game, verify signatures, contact a
server, or turn a file comparison into native Windows/manual acceptance.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import stat
from pathlib import Path

IDENTITY = "The Allotment - Garden World v0.2"
CASES = (
    "signature_and_archive_integrity", "offline_usb_install", "create_place_save_reopen",
    "higher_build_update", "download_cancel_and_interruption", "running_game_guard",
    "interrupted_activation_recovery", "offline_media_update", "previous_version_rollback",
    "save_and_elapsed_growth_retention", "native_screenshots", "production_channel",
)
MARKER = ".allotment-disposable-evidence"


def linked(path: Path) -> bool:
    try:
        metadata = path.lstat()
    except FileNotFoundError:
        return False
    return path.is_symlink() or bool(
        getattr(metadata, "st_file_attributes", 0) & getattr(stat, "FILE_ATTRIBUTE_REPARSE_POINT", 0x400)
    )


def write_new(path: Path, data: dict) -> None:
    with path.open("x", encoding="utf-8") as output:
        json.dump(data, output, indent=2, sort_keys=True)
        output.write("\n")


def prepare(root: Path, source: str) -> None:
    if len(source) != 40 or any(c not in "0123456789abcdef" for c in source):
        raise ValueError("Use the exact 40-character source commit")
    # A new directory is mandatory: accepting a pre-existing directory could
    # accidentally bless an owner's APPDATA tree as disposable.
    root.mkdir(parents=True, exist_ok=False)
    (root / MARKER).write_text("Disposable #30 verification data only\n", encoding="utf-8")
    (root / "appdata").mkdir()
    (root / "snapshots").mkdir()
    write_new(root / "acceptance.json", {
        "schema": 1, "source_commit": source, "host_platform": os.name,
        "native_execution": "NOT_RUN", "two_distinct_source_builds": "NOT_VERIFIED",
        "artifacts": {"baseline": "NOT_PROVIDED", "candidate": "NOT_PROVIDED"},
        "cases": {case: {"status": "NOT_RUN", "evidence": []} for case in CASES},
    })


def checked(root: Path) -> Path:
    # Reject link components before resolving: a substituted APPDATA directory
    # must not cause the collector to traverse a real user's saves.
    for path in (root, *root.parents):
        if linked(path):
            raise ValueError("Evidence root must not traverse symbolic links")
    if not (root / MARKER).is_file() or linked(root / MARKER):
        raise ValueError("Not an initialized disposable evidence workspace")
    if linked(root / "snapshots"):
        raise ValueError("Refusing a linked snapshot directory")
    return root.resolve()


def inventory(folder: Path) -> dict:
    if linked(folder):
        raise ValueError("Refusing a linked save root")
    result = {}
    if not folder.exists():
        raise ValueError("No disposable save exists yet; empty snapshots are not evidence")
    for directory, dirs, files in os.walk(folder, followlinks=False):
        for name in dirs + files:
            path = Path(directory) / name
            if linked(path):
                raise ValueError("Refusing linked save contents")
        for name in files:
            path = Path(directory) / name
            result[path.relative_to(folder).as_posix()] = {
                "size": path.stat().st_size,
                "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            }
    if not result:
        raise ValueError("Empty snapshots are not save retention evidence")
    return result


def snapshot(root: Path, label: str) -> None:
    root = checked(root)
    if not label or any(c not in "abcdefghijklmnopqrstuvwxyz0123456789-" for c in label):
        raise ValueError("Use a lowercase checkpoint label with hyphens")
    appdata = root / "appdata"
    folder = appdata / "Godot" / "app_userdata" / IDENTITY
    if linked(appdata):
        raise ValueError("Refusing a linked APPDATA directory")
    cursor = appdata
    for part in folder.relative_to(appdata).parts:
        cursor = cursor / part
        if linked(cursor):
            raise ValueError("Refusing linked save path")
    write_new(root / "snapshots" / f"{label}.json", {
        "host_platform": os.name, "native_acceptance": "NOT_ASSERTED",
        "files": inventory(folder),
    })


def compare(root: Path, before: str, after: str) -> bool:
    root = checked(root)
    # Resolve only a simple checkpoint filename; never arbitrary local paths.
    for label in (before, after):
        if not label or any(c not in "abcdefghijklmnopqrstuvwxyz0123456789-" for c in label):
            raise ValueError("Invalid checkpoint label")
        if linked(root / "snapshots" / f"{label}.json"):
            raise ValueError("Refusing a linked snapshot")
    a, b = (json.loads((root / "snapshots" / f"{label}.json").read_text()) for label in (before, after))
    unchanged = bool(a["files"]) and a["files"] == b["files"]
    print(json.dumps({"byte_identical": unchanged, "native_acceptance": "NOT_ASSERTED"}))
    return unchanged


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    init = sub.add_parser("prepare")
    init.add_argument("root", type=Path)
    init.add_argument("--source", required=True)
    snap = sub.add_parser("snapshot")
    snap.add_argument("root", type=Path)
    snap.add_argument("label")
    diff = sub.add_parser("compare")
    diff.add_argument("root", type=Path)
    diff.add_argument("before")
    diff.add_argument("after")
    args = parser.parse_args()
    if args.command == "prepare":
        prepare(args.root, args.source)
        print("Prepared disposable evidence workspace; all acceptance cases remain NOT_RUN")
    elif args.command == "snapshot":
        snapshot(args.root, args.label)
    elif not compare(args.root, args.before, args.after):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
