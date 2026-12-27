# Changelog

## 0.1.0 — Phase 1

- Workspace scaffold (`app/` + `core/`) on Blood 0.0.25.
- Vendored upstream `apps/bterm` v0.0.25 (MIT): multi-window/tab/split PTY
  terminal, VT emulation, command palette, themes, TOML config.
- `orbitcore`: git parsers/wrappers (status, branches, log, worktrees),
  GitHub `gh` detection + issue/PR JSON + command builders, shell picking
  (Windows/Linux orders), minimal config parser, SSH/plugin seams.
- Tests from Phase 1: `blood test` — 162 passed (149 upstream + 13 core).
- Known: Windows binary build blocked by upstream MSVC `__asm__` refusal;
  renderer root cause fixed (hb.h include path) — see docs/ARCHITECTURE.md.
