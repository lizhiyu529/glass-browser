#!/usr/bin/env python3
"""Pushes the working tree to GitHub through the REST API.

Used instead of `git push` because the container has no credential helper and
the token must not end up in a remote URL or in .git/config on disk.

  GH_TOKEN=... python3 tool/push.py [--message "commit message"]

Creates or reuses the `main` branch, then commits every tracked file in one
commit so CI sees a single build.
"""
import base64
import json
import os
import sys
import urllib.request

OWNER = os.environ.get("GH_OWNER", "lizhiyu529")
REPO = os.environ.get("GH_REPO", "glass-browser")
BRANCH = "main"
API = "https://api.github.com"

SKIP_DIRS = {".git", "build", ".dart_tool", ".gradle", "out"}
SKIP_FILES = {"pubspec.lock"}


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
            "User-Agent": "glass-browser-push",
        },
    )
    try:
        with urllib.request.urlopen(req) as response:
            body = response.read()
            return json.loads(body) if body else {}
    except urllib.error.HTTPError as error:
        detail = error.read().decode()
        raise SystemExit(f"{method} {path} -> {error.code}\n{detail}")


def iter_files(root):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [
            d for d in dirnames if d not in SKIP_DIRS and not d.startswith(".git")
        ]
        for name in filenames:
            if name in SKIP_FILES:
                continue
            full = os.path.join(dirpath, name)
            rel = os.path.relpath(full, root).replace(os.sep, "/")
            yield rel, full


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    message = "Update Glass Browser"
    if "--message" in sys.argv:
        message = sys.argv[sys.argv.index("--message") + 1]

    try:
        branch = request("GET", f"/repos/{OWNER}/{REPO}/branches/{BRANCH}")
    except SystemExit:
        branch = None

    if branch is None:
        parent_sha = None
        base_tree = None
    else:
        parent_sha = branch["commit"]["sha"]
        base_tree = request(
            "GET", f"/repos/{OWNER}/{REPO}/git/commits/{parent_sha}"
        )["tree"]["sha"]

    entries = []
    for rel, full in sorted(iter_files(root)):
        with open(full, "rb") as handle:
            content = handle.read()
        blob = request(
            "POST",
            f"/repos/{OWNER}/{REPO}/git/blobs",
            {
                "content": base64.b64encode(content).decode(),
                "encoding": "base64",
            },
        )
        entries.append(
            {
                "path": rel,
                "mode": "100755" if os.access(full, os.X_OK) else "100644",
                "type": "blob",
                "sha": blob["sha"],
            }
        )
        print(f"blob {rel} ({len(content)} bytes)")

    tree_payload = {"tree": entries}
    if base_tree:
        tree_payload["base_tree"] = base_tree
    tree = request("POST", f"/repos/{OWNER}/{REPO}/git/trees", tree_payload)

    commit_payload = {"message": message, "tree": tree["sha"]}
    if parent_sha:
        commit_payload["parents"] = [parent_sha]
    commit = request("POST", f"/repos/{OWNER}/{REPO}/git/commits", commit_payload)

    if parent_sha:
        request(
            "PATCH",
            f"/repos/{OWNER}/{REPO}/git/refs/heads/{BRANCH}",
            {"sha": commit["sha"], "force": False},
        )
    else:
        request(
            "POST",
            f"/repos/{OWNER}/{REPO}/git/refs",
            {"ref": f"refs/heads/{BRANCH}", "sha": commit["sha"]},
        )
    print(f"pushed {commit['sha']}")


if __name__ == "__main__":
    main()
