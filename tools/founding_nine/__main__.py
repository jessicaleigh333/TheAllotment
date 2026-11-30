"""Developer-only fixture generator and loopback read-only projection server."""
import argparse
import json
import os
from pathlib import Path

from .service import Authority, make_server


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='command', required=True)
    seed = commands.add_parser('seed', help='Create a NEW fictional nine-garden DB and private credential file')
    seed.add_argument('database', type=Path)
    seed.add_argument('credential_file', type=Path)
    serve = commands.add_parser('serve', help='Read-only loopback reports; no transfer/payment endpoints')
    serve.add_argument('database', type=Path)
    serve.add_argument('--port', type=int, default=8765)
    args = parser.parse_args()
    if args.command == 'seed':
        # Never replace any existing database, backup, symlink or credential file.
        if args.database.exists() or args.credential_file.exists() or args.database == args.credential_file:
            parser.error('Choose new, different fixture paths; no overwrite is permitted')
        with os.fdopen(os.open(args.database, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), 'wb'):
            pass
        with os.fdopen(os.open(args.credential_file, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), 'w') as output:
            authority = Authority(args.database)
            fixture = {'environment': 'fictional-local', 'owner_report_credential': authority.provision_report_owner(),
                       'gardens': [authority.provision_garden() for _ in range(9)]}
            json.dump(fixture, output, indent=2)
            output.write('\n')
        print('Created fictional fixtures. Credentials were written only to the requested private file.')
    else:
        if not args.database.is_file():
            parser.error('Seed a fictional database first')
        server = make_server(Authority(args.database), args.port)
        print(f'Fictional read-only dashboard: http://127.0.0.1:{server.server_address[1]} (owner Bearer credential required)', flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
        finally:
            server.server_close()


if __name__ == '__main__':
    main()
