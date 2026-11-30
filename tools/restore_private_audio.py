#!/usr/bin/env python3
"""Restore every audio file the Git checkout does not track (private-only audio) into the addon folder.

A GitHub clone carries only redistributable audio. Full local CDC builds must always carry the
complete library (353 files at the 1.3.3 build 5 baseline, never fewer). This copies the missing
files in from a full source, checking each against SOUND_MANIFEST.csv SHA-256.

    python tools/restore_private_audio.py --from "D:/CDC-Backups/CDC-1.3.3-BUILD5-FULL-TESTER.zip"
    python tools/restore_private_audio.py --from "D:/old-dev/ChoppersDeathCounter"
    python tools/restore_private_audio.py            # uses CDC_FULL_AUDIO_SOURCE or local.cdc.json

Source lookup order: --from, environment variable CDC_FULL_AUDIO_SOURCE, then "full_audio_source"
in local.cdc.json at the repo root (git-ignored; write it once per PC).

Never deletes anything and never overwrites a file that already exists.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import os
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDON = "ChoppersDeathCounter"


def configured_source() -> str | None:
    if os.environ.get("CDC_FULL_AUDIO_SOURCE"):
        return os.environ["CDC_FULL_AUDIO_SOURCE"]
    cfg = ROOT / "local.cdc.json"
    if cfg.is_file():
        return json.loads(cfg.read_text(encoding="utf-8")).get("full_audio_source")
    return None


def audio_rows(addon: Path):
    with (addon / "SOUND_MANIFEST.csv").open(encoding="utf-8-sig", newline="") as fh:
        return [r for r in csv.DictReader(fh) if r["Filename"].startswith("Sounds/")]


def restore(addon: Path, source: str | Path) -> tuple[int, list[str]]:
    """Copy missing manifest audio into addon from a folder or ZIP. Returns (restored, still_missing)."""
    source = Path(source)
    missing = [r for r in audio_rows(addon) if not (addon / r["Filename"]).is_file()]
    if not missing:
        return 0, []
    restored, failed = 0, []
    zf = zipfile.ZipFile(source) if source.suffix.lower() == ".zip" else None
    names = {}
    if zf:
        for n in zf.namelist():
            norm = n.replace("\\", "/")
            if f"{ADDON}/" in norm:
                names[norm.split(f"{ADDON}/", 1)[1]] = n
    src_addon = source / ADDON if (source / ADDON / f"{ADDON}.toc").is_file() else source
    try:
        for r in missing:
            rel = r["Filename"]
            if zf:
                data = zf.read(names[rel]) if rel in names else None
            else:
                p = src_addon / rel
                data = p.read_bytes() if p.is_file() else None
            if data is None or (r["SHA-256"] and hashlib.sha256(data).hexdigest() != r["SHA-256"]):
                failed.append(rel)
                continue
            dest = addon / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            with open(dest, "xb") as fh:          # never overwrite
                fh.write(data)
            restored += 1
    finally:
        if zf:
            zf.close()
    return restored, failed


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--from", dest="source")
    ap.add_argument("--addon", type=Path, default=ROOT / ADDON)
    a = ap.parse_args()
    source = a.source or configured_source()
    if not source:
        sys.exit("No full audio source. Pass --from, set CDC_FULL_AUDIO_SOURCE, or add "
                 '{"full_audio_source": "<path to full tester ZIP or folder>"} to local.cdc.json')
    restored, failed = restore(a.addon.resolve(), source)
    print(f"Restored {restored} audio file(s) from {source}.")
    if failed:
        print(f"NOT restored (absent from source or hash mismatch): {len(failed)}")
        for f in failed:
            print("  " + f)
        sys.exit(1)


if __name__ == "__main__":
    main()
