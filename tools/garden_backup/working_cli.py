"""Explicit encrypted working-state recovery/export CLI; secrets use getpass."""
import argparse
import getpass

from .working import WorkingStore


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=('create','check','export','import','recover','previous'))
    parser.add_argument('root')
    parser.add_argument('garden_id')
    parser.add_argument('--file', help='Explicit new encrypted export file or existing import file')
    args = parser.parse_args()
    try:
        if args.action == 'recover':
            recovery = getpass.getpass('Existing independent recovery secret: ')
            password = getpass.getpass('New unlock passphrase: ')
            replacement = getpass.getpass('New independent recovery secret: ')
            store = WorkingStore.recover_password(args.root,args.garden_id,recovery,password,replacement)
        else:
            password = getpass.getpass('Unlock passphrase: ')
            if args.action == 'create':
                recovery = getpass.getpass('Independent recovery secret kept separately: ')
                store = WorkingStore(args.root,args.garden_id,password,recovery=recovery,create=True)
            elif args.action == 'import':
                if not args.file: raise ValueError('Import file required')
                store = WorkingStore.import_new(args.file,args.root,args.garden_id,password)
            else:
                store = WorkingStore(args.root,args.garden_id,password)
                if args.action == 'export':
                    if not args.file: raise ValueError('New export filename required')
                    store.export_new(args.file)
                elif args.action == 'previous':
                    store.restore_previous()
        print('Authenticated working state; revision',store.revision,'members',len(store.state['files']),
              'previous-generation-recovery-required',store.recovered)
    except (ValueError,OSError,TypeError,KeyError):
        parser.exit(1,'Encrypted operation failed. Existing source was kept; inspect/reopen before retrying.\n')


if __name__ == '__main__': main()
