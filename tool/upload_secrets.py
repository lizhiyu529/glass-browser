#!/usr/bin/env python3
"""Uploads the release keystore and its passwords as Actions secrets.

Each value is sealed with the repository's public key (libsodium sealed box) so
the plaintext never leaves this process. Requires PyNaCl:
`python3 -m venv /tmp/venv && /tmp/venv/bin/pip install pynacl`.
"""
import base64
import json
import os
import sys
import urllib.request

from nacl import encoding, public

OWNER = os.environ.get("GH_OWNER", "lizhiyu529")
REPO = os.environ.get("GH_REPO", "glass-browser")
API = "https://api.github.com"


def request(method, path, payload=None):
    token = os.environ["GH_TOKEN"]
    data = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(
        API + path,
        data=data,
        method=method,
        headers={
            "Authorization": f"Bearer {token}",
            "Accept": "application/vnd.github+json",
            "X-GitHub-Api-Version": "2022-11-28",
            "Content-Type": "application/json",
            "User-Agent": "glass-browser-secrets",
        },
    )
    with urllib.request.urlopen(req) as response:
        body = response.read()
        return json.loads(body) if body else {}


def seal(public_key_b64, plaintext):
    key = public.PublicKey(public_key_b64.encode(), encoding.Base64Encoder())
    sealed = public.SealedBox(key).encrypt(plaintext.encode())
    return base64.b64encode(sealed).decode()


def put(name, value, key_b64, key_id):
    request(
        "PUT",
        f"/repos/{OWNER}/{REPO}/actions/secrets/{name}",
        {
            "encrypted_value": seal(key_b64, value),
            "key_id": key_id,
        },
    )
    print(f"secret {name} set ({len(value)} chars)")


def main():
    keystore = os.environ["KEYSTORE_PATH"]
    with open(keystore, "rb") as handle:
        keystore_b64 = base64.b64encode(handle.read()).decode()

    key_info = request("GET", f"/repos/{OWNER}/{REPO}/actions/secrets/public-key")
    key_b64, key_id = key_info["key"], key_info["key_id"]

    put("ANDROID_KEYSTORE_BASE64", keystore_b64, key_b64, key_id)
    put("ANDROID_KEYSTORE_PASSWORD", os.environ["KEYSTORE_PASSWORD"], key_b64, key_id)
    put("ANDROID_KEY_ALIAS", os.environ["KEY_ALIAS"], key_b64, key_id)
    put("ANDROID_KEY_PASSWORD", os.environ["KEY_PASSWORD"], key_b64, key_id)


if __name__ == "__main__":
    main()
