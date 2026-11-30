# Release workflow

1. Work on a feature branch from `develop`. Merge to `develop` when tests pass.
2. Bump the version in **all three places** in the same commit: `VERSION`, `## Version` in the TOC, and
   `S.BUILD` in `Sounds.lua`. The version test fails if they disagree.
3. `python tests/run_tests.py` (repo) and `python tests/run_tests.py --full --addon <full local folder>`.
4. Package:
   - **Dev**: `python tools/package.py dev` — local testing only.
   - **Closed tester**: `python tools/package.py tester --source <full local folder> --build N` — requires all
     353+ audio files; contains private audio; **never upload or attach to a GitHub release**.
   - **Public**: `python tools/package.py public` — redistributable audio only.
   Each package runs the regression tests on the staged copy first and refuses to overwrite an existing ZIP.
5. Live in-game check on WoW: Forever (`/cdc sounddiag`, a real death, the library preview). Record the result in
   `SESSION_HANDOFF.md`. Automated passes are never reported as in-game passes.
6. Merge `develop` into `main` and tag `vX.Y.Z-buildN` only after the in-game check.
7. Public distribution requires the owner's explicit approval.
