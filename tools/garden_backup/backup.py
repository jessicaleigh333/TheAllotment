"""Authenticated export of opaque vault bytes; never opens a game's save root."""

import base64
import json
import os
from pathlib import Path
import re
import stat
import struct
import tempfile

from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.scrypt import Scrypt


MAGIC = b"ALLOTMENT-VAULT\x00"
VERSION = 1
MAX_SNAPSHOT = 64 * 1024 * 1024
MAX_HEADER = 2048
MAX_ENVELOPE = len(MAGIC) + 4 + MAX_HEADER + 48 + MAX_SNAPSHOT + 16
KDF = {"name": "scrypt", "n": 65536, "r": 8, "p": 1}
KEYS = {"version", "garden_id", "kdf", "salt", "wrap_nonce", "data_nonce", "size"}


def _garden_id(value):
    if not isinstance(value, str) or not re.fullmatch(r"[0-9a-f]{32}", value):
        raise ValueError("Garden ID must be 32 lowercase hexadecimal characters.")
    return value


def _passphrase(value):
    if not isinstance(value, str) or not 12 <= len(value) <= 256:
        raise ValueError("Use a passphrase of 12 to 256 characters.")
    result = value.encode("utf-8")
    if len(result) > 1024:
        raise ValueError("Passphrase is too long.")
    return result


def _read_bounded(path, limit):
    # Read explicit snapshots only, never streams/devices or an implicit user:// root.
    descriptor = os.open(path, os.O_RDONLY | getattr(os, "O_NONBLOCK", 0))
    with os.fdopen(descriptor, "rb") as source:
        if not stat.S_ISREG(os.fstat(source.fileno()).st_mode):
            raise ValueError("Input must be a regular file.")
        if os.fstat(source.fileno()).st_size > limit:
            raise ValueError("Input exceeds the export size limit.")
        value = source.read(limit + 1)
    if len(value) > limit:
        raise ValueError("Input exceeds the export size limit.")
    return value


def _publish_new(path, value):
    """Publish a complete owner-readable file without replacing any existing path.

    Same-directory hard-link publication is deliberately fail-closed if unsupported.
    Native Windows/removable-filesystem durability is a later acceptance check.
    """
    target = Path(path)
    descriptor, temporary = tempfile.mkstemp(prefix=".allotment-export-", dir=target.parent)
    try:
        with os.fdopen(descriptor, "wb") as output:
            output.write(value)
            output.flush()
            os.fsync(output.fileno())
        # Unlike replace()/rename(), link() never overwrites a destination, even
        # if another process creates it while the cryptographic work is running.
        os.link(temporary, target)
    finally:
        os.unlink(temporary)


def _b64(value):
    return base64.b64encode(value).decode("ascii")


def _decode(value, length):
    if not isinstance(value, str):
        raise ValueError("Invalid backup header.")
    try:
        result = base64.b64decode(value, validate=True)
    except (ValueError, TypeError) as error:
        raise ValueError("Invalid backup header.") from error
    if len(result) != length or _b64(result) != value:
        raise ValueError("Invalid backup header.")
    return result


def _canonical(header):
    return json.dumps(header, sort_keys=True, separators=(",", ":"), ensure_ascii=True).encode("ascii")


def _kek(passphrase, salt):
    # Fixed parameters: an untrusted file cannot request arbitrary CPU/memory.
    return Scrypt(salt=salt, length=32, n=KDF["n"], r=KDF["r"], p=KDF["p"]).derive(passphrase)


def encrypt_snapshot(source, destination, garden_id, passphrase):
    """Encrypt explicit snapshot bytes to a new file, preserving source bytes."""
    plaintext = _read_bounded(source, MAX_SNAPSHOT)
    _publish_new(destination, seal_bytes(plaintext, garden_id, passphrase))


def seal_bytes(plaintext, garden_id, passphrase):
    """Seal bounded bytes in memory; no plaintext staging files."""
    garden_id = _garden_id(garden_id)
    password = _passphrase(passphrase)
    if not isinstance(plaintext, bytes) or len(plaintext) > MAX_SNAPSHOT:
        raise ValueError("Input exceeds the export size limit.")
    salt, wrap_nonce, data_nonce, data_key = os.urandom(16), os.urandom(12), os.urandom(12), os.urandom(32)
    header = {"version": VERSION, "garden_id": garden_id, "kdf": KDF,
              "salt": _b64(salt), "wrap_nonce": _b64(wrap_nonce),
              "data_nonce": _b64(data_nonce), "size": len(plaintext)}
    encoded = _canonical(header)
    prefix = MAGIC + struct.pack(">I", len(encoded)) + encoded
    wrapped = AESGCM(_kek(password, salt)).encrypt(wrap_nonce, data_key, b"wrap\x00" + prefix)
    ciphertext = AESGCM(data_key).encrypt(data_nonce, plaintext, b"data\x00" + prefix + wrapped)
    return prefix + wrapped + ciphertext


def decrypt_snapshot(source, destination, expected_garden_id, passphrase):
    """Authenticate and restore opaque bytes to a new file; never extract ZIPs."""
    envelope = _read_bounded(source, MAX_ENVELOPE)
    _publish_new(destination, open_bytes(envelope, expected_garden_id, passphrase))


def open_bytes(envelope, expected_garden_id, passphrase):
    """Authenticate bounded bytes before returning any plaintext."""
    expected_garden_id = _garden_id(expected_garden_id)
    password = _passphrase(passphrase)
    if not isinstance(envelope, bytes) or len(envelope) > MAX_ENVELOPE:
        raise ValueError("Input exceeds the export size limit.")
    offset = len(MAGIC)
    if not envelope.startswith(MAGIC) or len(envelope) < offset + 4:
        raise ValueError("Invalid backup format.")
    length = struct.unpack(">I", envelope[offset:offset + 4])[0]
    offset += 4
    if not 1 <= length <= MAX_HEADER or len(envelope) < offset + length:
        raise ValueError("Invalid backup header length.")
    encoded = envelope[offset:offset + length]
    try:
        header = json.loads(encoded)
    except (ValueError, UnicodeError) as error:
        raise ValueError("Invalid backup header.") from error
    if not isinstance(header, dict) or set(header) != KEYS or _canonical(header) != encoded:
        raise ValueError("Invalid backup header.")
    if type(header["version"]) is not int or header["version"] != VERSION:
        raise ValueError("Unsupported backup version.")
    if header["kdf"] != KDF or type(header["size"]) is not int or not 0 <= header["size"] <= MAX_SNAPSHOT:
        raise ValueError("Unsupported backup parameters.")
    if _garden_id(header["garden_id"]) != expected_garden_id:
        raise ValueError("Backup belongs to a different Garden ID.")
    salt = _decode(header["salt"], 16)
    wrap_nonce = _decode(header["wrap_nonce"], 12)
    data_nonce = _decode(header["data_nonce"], 12)
    offset += length
    if len(envelope) != offset + 48 + header["size"] + 16:
        raise ValueError("Backup is truncated or has trailing data.")
    prefix, wrapped, ciphertext = envelope[:offset], envelope[offset:offset + 48], envelope[offset + 48:]
    try:
        key = AESGCM(_kek(password, salt)).decrypt(wrap_nonce, wrapped, b"wrap\x00" + prefix)
        plaintext = AESGCM(key).decrypt(data_nonce, ciphertext, b"data\x00" + prefix + wrapped)
    except InvalidTag as error:
        raise ValueError("Unable to unlock backup: wrong passphrase or damaged data.") from error
    return plaintext
