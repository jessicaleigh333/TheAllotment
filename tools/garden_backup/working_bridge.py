"""Private inherited pipe adapter. No listeners, secret arguments or plaintext files.

Use a trusted explicit Python executable and this file's absolute path. The first
JSON line unlocks the explicit workspace; responses never include secrets. This
development adapter is not a packaged Windows credential-entry interface.
"""
import json
from pathlib import Path
import sys

if __package__ in (None, ''):
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tools.garden_backup.working import WorkingStore, MAX_STATE

MAX_LINE = 2 * MAX_STATE


def receive():
    line = sys.stdin.buffer.readline(MAX_LINE + 1)
    if not line:
        raise EOFError
    if len(line) > MAX_LINE or not line.endswith(b'\n'):
        raise ValueError('Invalid message')
    value = json.loads(line)
    if not isinstance(value, dict):
        raise ValueError('Invalid message')
    return value


def reply(value):
    print(json.dumps(value, separators=(',', ':')), flush=True)


def main():
    try:
        request = receive()
        if request.get('action') == 'recover':
            store = WorkingStore.recover_password(request['root'], request['garden'], request['recovery'], request['password'], request['new_recovery'])
        elif request.get('action') == 'open' and type(request.get('create')) is bool:
            store = WorkingStore(request['root'], request['garden'], request['password'],
                                 recovery=request.get('recovery'), create=request['create'])
        else:
            raise ValueError('Invalid unlock request')
        # Drop the unlock request rather than retaining password/recovery copies.
        del request
        reply({'ok': True, 'files': store.state['files'], 'revision': store.revision, 'recovered': store.recovered})
    except (ValueError, OSError, KeyError, TypeError, EOFError):
        reply({'ok': False, 'error': 'Workspace could not be unlocked. Existing state was kept.'})
        return
    while True:
        try:
            request = receive()
            if request.get('action') == 'close':
                return
            if request.get('action') == 'write' and request.get('revision') == store.revision:
                if not isinstance(request.get('updates'), dict):
                    raise ValueError('Invalid updates')
                store.write_many(request['updates'])
            elif request.get('action') == 'restore_previous':
                store.restore_previous()
            else:
                raise ValueError('Invalid or stale command')
            reply({'ok': True, 'files': store.state['files'], 'revision': store.revision, 'recovered': store.recovered})
        except EOFError:
            return
        except (ValueError, OSError, KeyError, TypeError):
            reply({'ok': False, 'error': 'Encrypted save was not confirmed. Reopen before retrying.'})


if __name__ == '__main__':
    main()
