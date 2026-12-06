"""Fail closed on a Godot verification transcript, including PASS: prefixes."""
import argparse
from pathlib import Path
import re


def verify(text: str, exit_code: int) -> None:
    if exit_code != 0:
        raise ValueError(f"Godot exited with {exit_code}")
    if re.search(r"(?m)^\s*(?:SCRIPT ERROR|ERROR:)", text):
        raise ValueError("Godot reported an error")
    if not re.search(r"(?m)^PASS(?::|\s)", text):
        raise ValueError("No explicit verification PASS line")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--exit-code", type=int, required=True)
    args = parser.parse_args()
    verify(args.log.read_text(encoding="utf-8-sig"), args.exit_code)
