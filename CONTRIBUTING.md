# Contributing

## Standards
- One addon, one unified user interface. No duplicate features or parallel settings windows.
- Lua 5.1 and the WoW: Forever API (`Interface: 16001`). Respect protected-action restrictions.
- Investigate before changing. Prefer small, modular, independently testable changes.
- Preserve backward compatibility, especially `ChoppersDeathCounterDB` keys and stable sound ids. Additive keys
  are fine; destructive migrations need owner approval.
- Do not reorganize `ChoppersDeathCounter/`. TOC load order and `Interface\AddOns\ChoppersDeathCounter\...`
  sound paths depend on it.
- UI redesigns start with a texture packet that is approved before any Lua UI work.
- Keep the version identical in `VERSION`, the TOC and `Sounds.lua` (`S.BUILD`).
- Run `python tests/run_tests.py` before every commit and before packaging.
- Automated verification is not live in-game verification. Never report one as the other.
- CDC is free. No monetization, donation prompts or paid tiers.

## Audio
Full local builds always carry the complete library (353 files minimum); never reduce it. Public
builds alone filter by redistribution status. Follow `docs/AUDIO_POLICY.md`. No file enters the addon without a manifest row. Unverified rights stay private.

## Git
- `main`: baselines and tested releases only. `develop`: integration. Feature branches from `develop`.
- Never commit SavedVariables, credentials, ZIP packages, private audio or users' custom sounds.
- No force-push, history rewrite, reset or branch deletion without owner approval.
- Update `SESSION_HANDOFF.md` at the end of every working session.
