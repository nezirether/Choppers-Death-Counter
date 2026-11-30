#!/usr/bin/env python3
"""Add every audio file in SOUND_MANIFEST.csv to the permanent protected baseline (tests/audio_baseline.csv).

The baseline is cumulative and append-only: new sounds join it, nothing ever leaves it.
Once protected, a sound that disappears from the manifest, the sound data or (in full builds) the disk
fails the regression tests. 353 files (1.3.3 build 5) is the starting minimum, not a limit.

    python tools/protect_audio.py        # run after adding sounds; full builds also run it automatically
"""
from __future__ import annotations

import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tests" / "audio_baseline.csv"


def protect_new(addon: Path = ROOT / "ChoppersDeathCounter") -> list[str]:
    with BASELINE.open(encoding="utf-8", newline="") as fh:
        known = {r["Sound ID"] for r in csv.DictReader(fh)}
    with (addon / "SOUND_MANIFEST.csv").open(encoding="utf-8-sig", newline="") as fh:
        new = [r for r in csv.DictReader(fh) if r["Filename"].startswith("Sounds/") and r["Sound ID"] not in known]
    if new:
        with BASELINE.open("a", encoding="utf-8", newline="") as fh:   # append only
            for r in new:
                fh.write(f"{r['Sound ID']},{r['Filename']},{r['SHA-256']}\r\n")
    return [r["Sound ID"] for r in new]


if __name__ == "__main__":
    added = protect_new()
    print(f"Protected {len(added)} new sound(s)." + (" " + ", ".join(added) if added else ""))
