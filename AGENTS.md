# CDC development requirements

ChatGPT/Codex has exclusive development responsibility. Claude is retired from CDC.
Read `SESSION_HANDOFF.md`, `CONTRIBUTING.md`, and the relevant project policies before editing.
Prepend a handoff entry after each development session with changes, verification methods,
automated and live results, and open items.

## Compatibility and scope

- Keep CDC standalone on Lua 5.1 and WoW: Forever Interface 16001. Follow the TOC load order,
  preserve the addon folder and asset paths, and respect protected-action restrictions.
- Preserve optional integration through `ChoppersDeathCounterAPI` v2. Keep the audio engine
  in CDC and preserve SavedVariables compatibility and stable sound IDs.
- Maintain one unified UI. Do not duplicate features or redesign the UI without an approved
  texture packet and explicit scope. CDC remains free, with no monetization.
- Prepare the texture packet before implementing new UI controls, including layout, existing
  texture references and control states. Keep explicit previews independent of rotation exclusions.
- Keep all CDC playback on the existing sound engine. Stop only handles returned for CDC playback.
  Keep one death trigger per observed GUID transition and apply exclusions to all automatic fallbacks.
- Keep `VERSION` and the runtime `S.BUILD` identical. Keep TOC `## Version` aligned with
  their semantic version. Preserve byte-identical root and addon copies of the sound manifest
  and credits.

## Complete audio library

- Every full local development and closed-tester build includes the entire cumulative library.
  The protected floor is 353 files. Add new manifest sounds to the append-only
  `tests/audio_baseline.csv` with `tools/protect_audio.py`.
- Restore ignored private audio from a verified full ZIP or folder using
  `tools/restore_private_audio.py`. A bare clone is insufficient for full development
  verification. Full packaging must stop if any manifest audio is missing.
- Follow `docs/AUDIO_POLICY.md` and `docs/RELEASE_WORKFLOW.md`. Redistribution status
  controls public packaging only. Keep private audio, custom sounds, packages, credentials
  and SavedVariables out of Git. Keep full-library ZIPs local.

## Testing and Git

- Branch from the latest `develop` for development work and target `develop` in pull
  requests. If the owner pins a pending development branch as the baseline, stack the PR on
  that branch so it shows the new build on its own. Keep `main` for baselines and tested releases.
- Run `python tests/run_tests.py` in full mode before commits and packaging. Use
  `tools/package.py dev` for local development candidates and leave staged tests enabled.
- Record automated and live verification separately. Never change the live installed addon.
  The owner installs candidates for live verification.
- Get owner approval before destructive file or SavedVariables changes, rewriting history,
  deleting branches, merging, pushing to `main`, tagging, publishing, or uploading tester packages.
