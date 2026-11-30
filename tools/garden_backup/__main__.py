"""Explicit-path CLI; passphrases are never command arguments or printed."""

import argparse
from getpass import getpass
from .backup import decrypt_snapshot, encrypt_snapshot


def main():
    parser = argparse.ArgumentParser(description="Local encrypted snapshot export spike; no game writes or ZIP extraction.")
    parser.add_argument("action", choices=("encrypt", "decrypt"))
    parser.add_argument("source")
    parser.add_argument("destination", help="New file only; existing files are never overwritten")
    parser.add_argument("--garden-id", required=True, help="Expected 32-character Garden ID (authenticated but visible metadata)")
    args = parser.parse_args()
    try:
        password = getpass("Backup passphrase: ")
        if args.action == "encrypt" and getpass("Confirm passphrase: ") != password:
            raise ValueError("Passphrases do not match.")
        operation = encrypt_snapshot if args.action == "encrypt" else decrypt_snapshot
        operation(args.source, args.destination, args.garden_id, password)
    except (OSError, ValueError) as error:
        parser.exit(1, f"Export failed: {error}\n")
    print("Created new file. Existing game saves were not changed.")


if __name__ == "__main__":
    main()
