#!/usr/bin/env python3
"""Compare an addon folder with a packaged ZIP, file by file (SHA-256).

    python tools/verify_against_zip.py CDC-1.3.3-BUILD5-FULL-TESTER.zip
    python tools/verify_against_zip.py CDC-1.3.3-BUILD5-FULL-TESTER.zip --addon "D:/path/ChoppersDeathCounter"
    python tools/verify_against_zip.py X.zip --tracked-only    # ignore files the repo does not track (private audio)

Read only: never modifies either side.
"""
from __future__ import annotations

import argparse
import hashlib
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDON = "ChoppersDeathCounter"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("zip", type=Path)
    ap.add_argument("--addon", type=Path, default=ROOT / ADDON)
    ap.add_argument("--tracked-only", action="store_true")
    a = ap.parse_args()

    tracked = None
    if a.tracked_only:
        out = subprocess.run(["git", "ls-files", ADDON], cwd=ROOT, capture_output=True, text=True, check=True).stdout
        tracked = {line[len(ADDON) + 1:] for line in out.splitlines()}

    zipped = {}
    with zipfile.ZipFile(a.zip) as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            name = info.filename.replace("\\", "/")
            if not name.startswith(ADDON + "/"):
                continue
            zipped[name[len(ADDON) + 1:]] = hashlib.sha256(z.read(info)).hexdigest()

    local = {}
    for p in a.addon.rglob("*"):
        if p.is_file():
            local[p.relative_to(a.addon).as_posix()] = hashlib.sha256(p.read_bytes()).hexdigest()

    if tracked is not None:
        zipped = {k: v for k, v in zipped.items() if k in tracked}
        local = {k: v for k, v in local.items() if k in tracked}

    only_zip = sorted(set(zipped) - set(local))
    only_local = sorted(set(local) - set(zipped))
    differ = sorted(k for k in set(zipped) & set(local) if zipped[k] != local[k])
    same = len(set(zipped) & set(local)) - len(differ)
    print(f"identical: {same}   differ: {len(differ)}   only in ZIP: {len(only_zip)}   only in folder: {len(only_local)}")
    for label, items in (("DIFFERS", differ), ("ONLY IN ZIP", only_zip), ("ONLY IN FOLDER", only_local)):
        for k in items:
            print(f"  {label}: {k}")
    sys.exit(1 if (differ or only_zip or only_local) else 0)


if __name__ == "__main__":
    main()
