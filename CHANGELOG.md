# Changelog (project)

Player-facing release notes ship inside the addon at `ChoppersDeathCounter/CHANGELOG.md`.
This file records repository and tooling changes.

## [Unreleased]

### 1.3.3 Build 7

- Added the control texture packet for the existing unified settings window.
- Added independent Personal, Party and Raid sound settings with Random, Sequential and Shuffle order.
- Added persisted rotation exclusions, bulk inclusion controls, Stop Sound and `/cdc stop`.
- Kept all 12 prior automated checks and added coverage for rotation, trigger routing and stop ownership.

## 2026-11-30 — Repository initialized at 1.3.3 build 5
- Imported `ChoppersDeathCounter/` unchanged from `CDC-1.3.3-BUILD5-FULL-TESTER.zip` (verified file by file).
- 74 private-only audio files excluded from Git tracking; kept locally.
- Added automated regression tests (`tests/`), packaging for dev / closed tester / public builds and a ZIP
  verification tool (`tools/`), project documentation and session handoff.
- No runtime, UI or feature changes.
