"""Explicit-path lab CLI. Passphrases never appear in process arguments/output."""
import argparse
from getpass import getpass
import json

from . import backup
from .generations import GenerationStore, migrate_legacy_snapshot


def main():
    parser = argparse.ArgumentParser(description="Opt-in encrypted local-vault generations; not an active-save replacement")
    parser.add_argument("action", choices=("commit", "check", "restore", "verify-restore", "recover", "migrate"))
    parser.add_argument("root", help="Explicit dedicated generation directory; never an active game save root")
    parser.add_argument("--garden-id", required=True)
    parser.add_argument("--snapshot", help="Immutable Godot portable snapshot ZIP copy")
    parser.add_argument("--expected-revision", type=int)
    parser.add_argument("--destination", help="New output root only")
    parser.add_argument("--identity-json", help="For legacy ZIP migration only: local_profile_id/display_name JSON")
    args = parser.parse_args()
    try:
        password = getpass("Private save passphrase: ")
        store = GenerationStore(args.root, args.garden_id, password)
        if args.action in ("commit", "migrate"):
            if not args.snapshot or args.expected_revision is None:
                parser.error("commit/migrate require --snapshot and --expected-revision")
            value = backup._read_bounded(args.snapshot, backup.MAX_SNAPSHOT)
            if args.action == "migrate":
                if not args.identity_json:
                    parser.error("migrate requires --identity-json")
                identity = json.loads(backup._read_bounded(args.identity_json, 4096))
                value = migrate_legacy_snapshot(value, args.garden_id, identity["local_profile_id"], identity["display_name"])
            revision = store.commit(value, expected_revision=args.expected_revision)
            print(f"Committed encrypted generation {revision}. Existing snapshot and game saves retained.")
        elif args.action == "check":
            loaded = store.load()
            print(f"Authenticated generation {loaded['revision']}; recovered={loaded['recovered']}.")
        else:
            if not args.destination:
                parser.error("restore/verify-restore/recover require --destination")
            if args.action == "restore":
                store.restore_new(args.destination)
                store.verify_restore(args.destination)
                print("Created verified plaintext restore copy. No active game save was replaced.")
            elif args.action == "verify-restore":
                store.verify_restore(args.destination)
                print("Restore receipt and exact file inventory verified.")
            else:
                store.recover_into(args.destination)
                print("Created new encrypted store from authenticated generation. Source retained.")
    except (OSError, ValueError, KeyError, TypeError) as error:
        parser.exit(1, f"Generation operation failed: {error}\n")


if __name__ == "__main__":
    main()
