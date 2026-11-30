#!/usr/bin/env python3
"""CDC automated regression tests.

Static and headless checks only. Passing here is AUTOMATED verification;
it is never a substitute for live in-game verification on WoW: Forever.

Usage:
    python tests/run_tests.py                 # FULL local tree (default): every baseline audio file required
    python tests/run_tests.py --tracked-only  # bare GitHub clone without private audio (never a dev baseline)
    python tests/run_tests.py --addon PATH    # test another copy of the addon folder (e.g. a built package)
    python tests/run_tests.py --public        # assert the tree is a public package (no private audio)

Mandatory rule: full local builds keep the complete sound library (tests/audio_baseline.csv,
353 files at 1.3.3 build 5). Restore missing audio with tools/restore_private_audio.py.

Requires Python 3.9+ and `pip install lupa` (bundles a real Lua 5.1 interpreter).
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import re
import subprocess
import sys
import traceback
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDON_NAME = "ChoppersDeathCounter"
FULL_AUDIO_COUNT = 353
AUDIO_EXT = {".mp3", ".ogg", ".wav"}

results: list[tuple[str, bool, str]] = []


def check(name):
    def deco(fn):
        def run(ctx):
            try:
                msg = fn(ctx) or ""
                results.append((name, True, msg))
            except AssertionError as e:
                results.append((name, False, str(e)))
            except Exception:  # noqa: BLE001
                results.append((name, False, traceback.format_exc(limit=3)))
        run.__name__ = fn.__name__
        CHECKS.append(run)
        return fn
    return deco


CHECKS = []


# ---------------------------------------------------------------- helpers
def read_toc(addon: Path):
    meta, files = {}, []
    for line in (addon / f"{ADDON_NAME}.toc").read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        if line.startswith("##"):
            k, _, v = line[2:].partition(":")
            meta[k.strip()] = v.strip()
        elif line and not line.startswith("#"):
            files.append(line.replace("\\", "/"))
    return meta, files


def manifest(path: Path):
    with path.open(encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def sha256(p: Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def lua_entries(path: Path):
    """(id, file) pairs from AddCategory tables: { "id", "Name", "file" }."""
    text = path.read_text(encoding="utf-8")
    return re.findall(r'\{\s*"([a-z0-9_]+)",\s*"[^"]*",\s*"([^"]+)"\s*\}', text)


def new_lua():
    try:
        from lupa import lua51
    except ImportError as e:  # pragma: no cover
        raise AssertionError("lupa is not installed: pip install lupa") from e
    return lua51.LuaRuntime(unpack_returned_tuples=True)


# ---------------------------------------------------------------- checks
@check("TOC: interface, saved variables, every listed file exists")
def t_toc(ctx):
    meta, files = read_toc(ctx.addon)
    assert meta.get("Interface") == "16001", f"Interface is {meta.get('Interface')}, expected 16001"
    assert meta.get("SavedVariablesPerCharacter") == "ChoppersDeathCounterDB", "SavedVariablesPerCharacter changed"
    missing = [f for f in files if not (ctx.addon / f).is_file()]
    assert not missing, f"TOC lists missing files: {missing}"
    return f"{len(files)} files load in order"


@check("Version consistency: VERSION, TOC and runtime BUILD string")
def t_version(ctx):
    version = (ROOT / "VERSION").read_text().strip()          # e.g. "1.3.3 build 5"
    semver = version.split()[0]
    meta, _ = read_toc(ctx.addon)
    assert meta.get("Version") == semver, f"TOC Version {meta.get('Version')} != VERSION {semver}"
    m = re.search(r'S\.BUILD\s*=\s*"([^"]+)"', (ctx.addon / "Sounds.lua").read_text(encoding="utf-8"))
    assert m and m.group(1) == version, f"Sounds.lua BUILD {m and m.group(1)!r} != VERSION {version!r}"
    return version


@check("Lua 5.1 syntax: every .lua file compiles")
def t_syntax(ctx):
    lua = new_lua()
    compile_ = lua.eval("function(src, name) local f, err = loadstring(src, '@'..name); return err end")
    bad = []
    files = sorted(ctx.addon.rglob("*.lua"))
    for f in files:
        err = compile_(f.read_text(encoding="utf-8"), f.name)
        if err:
            bad.append(err)
    assert not bad, "\n".join(bad)
    return f"{len(files)} files"


@check("Manifest: unique ids, root copies identical to runtime copies")
def t_manifest(ctx):
    rows = manifest(ctx.addon / "SOUND_MANIFEST.csv")
    ids = [r["Sound ID"] for r in rows]
    dupes = {i for i in ids if ids.count(i) > 1}
    assert not dupes, f"duplicate sound ids: {sorted(dupes)}"
    if ctx.addon == ROOT / ADDON_NAME:
        for name in ("SOUND_MANIFEST.csv", "SOUND_CREDITS.md"):
            assert (ROOT / name).read_bytes() == (ctx.addon / name).read_bytes(), \
                f"{name} at repo root differs from {ADDON_NAME}/{name}"
    return f"{len(rows)} entries"


@check("Audio: public files present and hash-verified; private files hash-verified when present")
def t_audio(ctx):
    rows = manifest(ctx.addon / "SOUND_MANIFEST.csv")
    file_rows = [r for r in rows if r["Filename"].startswith("Sounds/")]
    missing_public, bad_hash, private_present = [], [], 0
    for r in file_rows:
        p = ctx.addon / r["Filename"]
        public = r["In public package"] == "yes"
        if not p.is_file():
            if public or ctx.full:
                missing_public.append(r["Filename"])
            continue
        if not public:
            private_present += 1
        if r["SHA-256"] and sha256(p) != r["SHA-256"]:
            bad_hash.append(r["Filename"])
    assert not missing_public, f"missing audio: {missing_public[:10]} ({len(missing_public)})"
    assert not bad_hash, f"hash mismatch: {bad_hash[:10]} ({len(bad_hash)})"
    on_disk = [p for p in (ctx.addon / "Sounds").rglob("*") if p.suffix.lower() in AUDIO_EXT
               and "custom" not in p.relative_to(ctx.addon / "Sounds").parts]
    listed = {r["Filename"] for r in file_rows}
    unlisted = [str(p.relative_to(ctx.addon)).replace("\\", "/") for p in on_disk
                if str(p.relative_to(ctx.addon)).replace("\\", "/") not in listed]
    assert not unlisted, f"audio files not in manifest: {unlisted[:10]}"
    if ctx.full:
        with (ROOT / "tests" / "audio_baseline.csv").open(encoding="utf-8", newline="") as fh:
            floor = max(FULL_AUDIO_COUNT, sum(1 for _ in csv.DictReader(fh)))
        assert len(on_disk) >= floor, f"{len(on_disk)} audio files, below the protected minimum of {floor}"
    if ctx.public:
        assert private_present == 0, f"{private_present} private-only audio files in a public tree"
    pub = sum(1 for r in file_rows if r["In public package"] == "yes")
    return f"{len(on_disk)} on disk ({pub} public in manifest, {private_present} private present)"


@check("Sound data: SoundData.lua uses public files only; SoundDataPrivate.lua uses private files only")
def t_sound_data(ctx):
    rows = {r["Filename"]: r for r in manifest(ctx.addon / "SOUND_MANIFEST.csv")}
    leaks, unknown = [], []
    for _id, f in lua_entries(ctx.addon / "SoundData.lua"):
        r = rows.get("Sounds/" + f)
        if r is None:
            unknown.append(f)
        elif r["In public package"] != "yes":
            leaks.append(f)
    priv = lua_entries(ctx.addon / "SoundDataPrivate.lua")
    for _id, f in priv:
        r = rows.get("Sounds/" + f)
        if r is None:
            unknown.append(f)
        elif r["In public package"] != "no":
            leaks.append("private table lists public file " + f)
    assert not unknown, f"entries not in manifest: {unknown}"
    assert not leaks, f"public/private mix-up: {leaks}"
    if ctx.public:
        assert not priv, "public package still registers private sounds"
    return f"{len(lua_entries(ctx.addon / 'SoundData.lua'))} public + {len(priv)} private registrations"


def load_headless(ctx):
    _meta, files = read_toc(ctx.addon)
    lua = new_lua()
    lua.execute((ROOT / "tests" / "wow_stub.lua").read_text(encoding="utf-8"))
    loader = lua.eval("""function(src, name, ns)
        local f, err = loadstring(src, '@'..name)
        if not f then return err end
        local ok, e = pcall(f, 'ChoppersDeathCounter', ns)
        if not ok then return tostring(e) end
    end""")
    ns = lua.table()
    for f in files:
        err = loader((ctx.addon / f).read_text(encoding="utf-8"), f, ns)
        assert not err, f"{f}: {err}"
    fire = lua.eval("""function(...) local ok, e = pcall(STUB_FIRE, ...) if not ok then return tostring(e) end end""")
    for ev in (("ADDON_LOADED", ADDON_NAME), ("PLAYER_LOGIN",), ("PLAYER_ENTERING_WORLD", True, False)):
        err = fire(*ev)
        assert not err, f"{ev[0]}: {err}"
    return lua, ns


@check("Headless load: whole TOC loads in Lua 5.1 with a stubbed WoW API, events fire, a sound resolves")
def t_headless(ctx):
    lua, ns = load_headless(ctx)
    sounds = ns["Sounds"]
    assert sounds is not None, "CDC.Sounds was not created"
    n = len(list(sounds["list"].values())) if sounds["list"] else 0
    assert n > 0, "no sounds registered"
    slash = lua.eval("function() local n=0 for k in pairs(SlashCmdList) do n=n+1 end return n end")()
    assert slash > 0, "no slash command registered"
    api = lua.globals()["ChoppersDeathCounterAPI"]
    assert api is not None and api["apiVersion"] == 2, "ChoppersDeathCounterAPI v2 not exposed"
    # Playback path (stubbed): default channel is Master and a CDC file sound
    # resolves to a path inside this addon folder that exists on disk.
    db = ns["db"]
    assert db is not None and db["annChannel"] == "Master", f"default channel is {db and db['annChannel']}, expected Master"
    play = lua.eval("""function(ns, id)
        STUB_CALLS.PlaySoundFile = {}
        local ok, r = pcall(ns.Announcer.PlayById, ns.Announcer, id)
        if not ok then return 'error: '..tostring(r) end
        local c = STUB_CALLS.PlaySoundFile[1]
        if not c then return 'no PlaySoundFile call' end
        return c[1]..'|'..tostring(c[2])
    end""")
    first_file = next(r for r in manifest(ctx.addon / "SOUND_MANIFEST.csv")
                      if r["In public package"] == "yes" and r["Filename"].startswith("Sounds/"))
    out = play(ns, first_file["Sound ID"])
    assert "|" in out, f"playing {first_file['Sound ID']}: {out}"
    path, channel = out.split("|")
    assert channel == "Master", f"played on {channel}, expected Master"
    prefix = "Interface\\AddOns\\ChoppersDeathCounter\\"
    assert path.startswith(prefix), f"unexpected sound path {path}"
    assert (ctx.addon / path[len(prefix):].replace("\\", "/")).is_file(), f"sound path does not exist: {path}"
    missing = lua.eval("function() local t={} for k in pairs(STUB_MISSING or {}) do t[#t+1]=k end table.sort(t) return table.concat(t, ', ') end")()
    note = f"; globals read as nil (absent in stub): {missing}" if missing else ""
    return f"{n} sounds registered, /cdc registered, API v{api['apiVersion']}{note}"


def run_scenario(ctx, name):
    lua, ns = load_headless(ctx)
    scenario = (ROOT / "tests" / f"{name}.lua").read_text(encoding="utf-8")
    lua.eval("function(source, name, ns) assert(loadstring(source, '@' .. name))(ns) end")(scenario, name, ns)


@check("Playback: random fallback and active handle preservation")
def t_playback(ctx):
    run_scenario(ctx, "playback")


@check("Death detection: repeated notifications, spirit release, reload and resurrection")
def t_death_events(ctx):
    run_scenario(ctx, "death_events")


@check("Providers: late addon discovery and late SharedMedia sound registration")
def t_providers(ctx):
    run_scenario(ctx, "providers")


@check("Rotation: ordering, exclusions, fallback and saved settings")
def t_rotation(ctx):
    run_scenario(ctx, "rotation")


@check("Trigger settings: personal, party and raid routing without duplicate notices")
def t_triggers(ctx):
    run_scenario(ctx, "triggers")


@check("Stop sound: CDC handles, unavailable handles and diagnostic cancellation")
def t_stop(ctx):
    run_scenario(ctx, "stop_sound")


@check("Audio baseline: no sound removed from manifest, data files or (full builds) disk")
def t_baseline(ctx):
    with (ROOT / "tests" / "audio_baseline.csv").open(encoding="utf-8", newline="") as fh:
        base = list(csv.DictReader(fh))
    assert len(base) >= FULL_AUDIO_COUNT, f"protected baseline shrank to {len(base)} (minimum {FULL_AUDIO_COUNT})"
    rows = {r["Sound ID"]: r for r in manifest(ctx.addon / "SOUND_MANIFEST.csv")}
    known = {b["Sound ID"] for b in base}
    unprotected = [i for i, r in rows.items() if r["Filename"].startswith("Sounds/") and i not in known]
    if not ctx.public:
        assert not unprotected, (f"{len(unprotected)} new sound(s) not yet protected: {unprotected[:10]}. "
                                 "Run: python tools/protect_audio.py")
    gone = [b["Sound ID"] for b in base if b["Sound ID"] not in rows]
    if ctx.public:
        gone = [g for g in gone if g in rows]  # public manifest is filtered by design
    else:
        assert not gone, f"{len(gone)} baseline sounds removed from SOUND_MANIFEST.csv: {gone[:10]}"
    if not ctx.public:
        registered = {i for i, _ in lua_entries(ctx.addon / "SoundData.lua")} | \
                     {i for i, _ in lua_entries(ctx.addon / "SoundDataPrivate.lua")}
        unreg = [b["Sound ID"] for b in base if b["Sound ID"] not in registered]
        assert not unreg, f"{len(unreg)} baseline sounds no longer registered: {unreg[:10]}"
    missing = [b["Filename"] for b in base if not (ctx.addon / b["Filename"]).is_file()
               and (not ctx.public or rows.get(b["Sound ID"], {}).get("In public package") == "yes")]
    if ctx.full:
        assert not missing, (f"FULL BUILD IS REDUCED: {len(missing)} of {len(base)} baseline audio files missing "
                             f"(e.g. {missing[:3]}). Run: python tools/restore_private_audio.py --from <full source>")
        return f"all {len(base)} baseline audio files present"
    if ctx.public:
        assert not missing, f"public audio missing: {missing[:10]}"
        return "public subset present"
    return f"TRACKED-ONLY tree: {len(missing)} private files absent (not a valid dev baseline)"


@check("Git hygiene: private audio and SavedVariables are ignored, never tracked")
def t_git(ctx):
    if ctx.addon != ROOT / ADDON_NAME or not (ROOT / ".git").exists():
        return "skipped (not a git checkout)"
    tracked = subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n")
    priv = {r["Filename"] for r in manifest(ROOT / "SOUND_MANIFEST.csv") if r["In public package"] == "no"}
    bad = [t for t in tracked if t.startswith(f"{ADDON_NAME}/") and t[len(ADDON_NAME) + 1:] in priv]
    bad += [t for t in tracked if t.lower().endswith((".zip", ".7z")) or "/WTF/" in t or t.startswith("WTF/")]
    assert not bad, f"must not be tracked: {bad[:10]}"
    return f"{len(tracked) - 1} tracked files clean"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--addon", type=Path, default=ROOT / ADDON_NAME)
    ap.add_argument("--full", action="store_true", help="(default) require the complete audio baseline")
    ap.add_argument("--tracked-only", action="store_true", help="bare clone: allow private audio to be absent")
    ap.add_argument("--public", action="store_true", help="require a public tree (no private audio)")
    ctx = ap.parse_args()
    ctx.full = not (ctx.tracked_only or ctx.public)
    ctx.addon = ctx.addon.resolve()
    for c in CHECKS:
        c(ctx)
    width = max(len(n) for n, _, _ in results)
    for name, ok, msg in results:
        print(f"[{'PASS' if ok else 'FAIL'}] {name.ljust(width)}  {msg.splitlines()[0] if ok and msg else ''}")
        if not ok:
            print("       " + msg.replace("\n", "\n       "))
    failed = sum(1 for _, ok, _ in results if not ok)
    print(f"\n{len(results) - failed}/{len(results)} automated checks passed "
          f"(automated only - not live in-game verification)")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
