#!/usr/bin/env python3
"""Build CDC packages.

    python tools/package.py dev                 # FULL local dev build (all audio, never fewer than the baseline)
    python tools/package.py tester --build 6    # FULL closed tester build (all audio)
    python tools/package.py public              # public build: only audio with confirmed redistribution rights

MANDATORY RULE: dev and tester are full builds. They always carry every alert, sound, song, voice
pack, announcement and effect (353 audio files minimum, tests/audio_baseline.csv). Missing private
audio is restored automatically first (tools/restore_private_audio.py: --private-from, env
CDC_FULL_AUDIO_SOURCE, or local.cdc.json). If anything is still missing, the build stops.
Redistribution status only affects public builds.

Options:
    --source PATH   addon folder to package (default: ./ChoppersDeathCounter).
    --private-from PATH  full tester ZIP or folder to restore missing audio from (full builds).
    --out DIR       output folder (default: ./dist). Existing ZIPs are never overwritten.
    --skip-tests    not recommended; packaging normally refuses to continue when tests fail.

The regression tests (tests/run_tests.py) run against the staged folder before anything is zipped.
They are automated checks only: every build still needs live in-game verification.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import io
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import protect_audio  # noqa: E402
import restore_private_audio  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
ADDON = "ChoppersDeathCounter"

PUBLIC_PRIVATE_STUB = """local _, CDC = ...

-- Public build: audio without confirmed redistribution rights is not included,
-- so nothing is registered here. Closed tester builds ship the full table.
"""

PUBLIC_NOTICE_FILES = ("PRIVATE_TEST_NOTICE.txt", "TESTER_README.txt")


def git_short_sha() -> str:
    try:
        return subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT,
                              capture_output=True, text=True, check=True).stdout.strip()
    except Exception:  # noqa: BLE001
        return "nogit"


def private_files(source: Path) -> set[str]:
    with (source / "SOUND_MANIFEST.csv").open(encoding="utf-8-sig", newline="") as fh:
        return {r["Filename"] for r in csv.DictReader(fh)
                if r["In public package"] == "no" and r["Filename"].startswith("Sounds/")}


def stage(source: Path, dest: Path, mode: str):
    priv = private_files(source)
    for p in sorted(source.rglob("*")):
        if not p.is_file():
            continue
        rel = p.relative_to(source).as_posix()
        parts = rel.split("/")
        if parts[:2] == ["Sounds", "custom"] and parts[-1] != "PUT_YOUR_SOUNDS_HERE.txt" and mode != "dev":
            continue  # a packager's own custom sounds never ship
        if mode == "public" and (rel in priv or rel.startswith("Sounds/private/") or parts[-1] in PUBLIC_NOTICE_FILES):
            continue
        target = dest / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p, target)
    if mode == "public":
        (dest / "SoundDataPrivate.lua").write_text(PUBLIC_PRIVATE_STUB, encoding="utf-8", newline="\n")
        # Ship a manifest that lists only what is in the package.
        src = (source / "SOUND_MANIFEST.csv").read_text(encoding="utf-8-sig")
        rows = list(csv.DictReader(io.StringIO(src)))
        out = io.StringIO()
        w = csv.DictWriter(out, fieldnames=list(rows[0].keys()), lineterminator="\r\n")
        w.writeheader()
        w.writerows(r for r in rows if r["In public package"] == "yes")
        (dest / "SOUND_MANIFEST.csv").write_text(out.getvalue(), encoding="utf-8", newline="")
        (dest / "Sounds" / "private").mkdir(exist_ok=True)


def run_tests(addon_dir: Path, mode: str) -> bool:
    cmd = [sys.executable, str(ROOT / "tests" / "run_tests.py"), "--addon", str(addon_dir)]
    if mode in ("dev", "tester"):
        cmd.append("--full")
    if mode == "public":
        cmd.append("--public")
    print("Running regression tests:", " ".join(cmd[1:]))
    return subprocess.run(cmd).returncode == 0


def zip_dir(stage_root: Path, zip_path: Path):
    with zipfile.ZipFile(zip_path, "x", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in sorted(stage_root.rglob("*")):
            if p.is_file():
                z.write(p, p.relative_to(stage_root).as_posix())


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("mode", choices=["dev", "tester", "public"])
    ap.add_argument("--source", type=Path, default=ROOT / ADDON)
    ap.add_argument("--out", type=Path, default=ROOT / "dist")
    ap.add_argument("--private-from", help="full ZIP or folder to restore missing audio from")
    ap.add_argument("--build", type=int, help="tester build number (default: from VERSION)")
    ap.add_argument("--skip-tests", action="store_true")
    a = ap.parse_args()

    version = (ROOT / "VERSION").read_text().strip()          # "1.3.3 build 5"
    semver, build = version.split()[0], (a.build or int(version.split()[-1]))
    names = {
        "dev": f"CDC-{semver}-BUILD{build}-DEV-{git_short_sha()}.zip",
        "tester": f"CDC-{semver}-BUILD{build}-FULL-TESTER.zip",
        "public": f"CDC-{semver}-PUBLIC.zip",
    }
    a.out.mkdir(parents=True, exist_ok=True)
    zip_path = a.out / names[a.mode]
    if zip_path.exists():
        sys.exit(f"Refusing to overwrite {zip_path}. Move it aside or bump the build number.")

    if a.mode in ("dev", "tester"):
        # Full build: restore any audio missing from the source folder (additive, never overwrites).
        src = a.private_from or restore_private_audio.configured_source()
        if src:
            n, failed = restore_private_audio.restore(a.source.resolve(), src)
            if n:
                print(f"Restored {n} audio file(s) into {a.source} from {src}")
        if a.source.resolve() == (ROOT / ADDON).resolve():
            added = protect_audio.protect_new(a.source.resolve())   # cumulative, append-only baseline
            if added:
                print(f"Protected {len(added)} new sound(s) in tests/audio_baseline.csv: commit this file.")
        missing = [r["Filename"] for r in restore_private_audio.audio_rows(a.source.resolve())
                   if not (a.source.resolve() / r["Filename"]).is_file()]
        if missing:
            sys.exit(f"FULL BUILD STOPPED: {len(missing)} audio file(s) missing, e.g. {missing[:3]}.\n"
                     "Restore them first: python tools/restore_private_audio.py --from <full tester ZIP or folder>")

    with tempfile.TemporaryDirectory() as tmp:
        stage_root = Path(tmp)
        addon_dir = stage_root / ADDON
        stage(a.source.resolve(), addon_dir, a.mode)
        if not a.skip_tests and not run_tests(addon_dir, a.mode):
            sys.exit("Tests failed: package not built.")
        zip_dir(stage_root, zip_path)

    digest = hashlib.sha256(zip_path.read_bytes()).hexdigest()
    (zip_path.with_suffix(zip_path.suffix + ".sha256")).write_text(f"{digest}  {zip_path.name}\n")
    print(f"\nBuilt {zip_path}\nSHA-256 {digest}")
    if a.mode in ("dev", "tester"):
        print("CLOSED TESTING ONLY: contains audio without redistribution rights. Do not upload.")
    print("Automated checks only. Live in-game verification is still required.")


if __name__ == "__main__":
    main()
