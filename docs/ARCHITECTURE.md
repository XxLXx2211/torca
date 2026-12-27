# Torca architecture

## Stack (verified in Phase 0, Blood 0.0.25)

| Layer | Choice | Evidence |
|---|---|---|
| Language | Blood 0.0.25 | `blood --version` |
| PTY | `pkg/pty`: POSIX `posix_openpt/setsid/TIOCSWINSZ`; Windows pure-Blood ConPTY | `pty/README.md`, `pty.c` |
| VT emulation | `pkg/vt` (pure Blood, zero FFI) | `vt/terminal.blood` |
| Terminal pane | `pkg/ui.terminal` (`PaneState`, `LocalSession`, `WorkspaceManager`) | upstream README |
| GUI | `pkg/ui` native windows (macOS/Linux/Windows hosts) | `ui/package.blood` |
| Git | `git` subprocess via `std.sys.Process.run_status` (`.Process` cap) | `core/git.blood` |
| GitHub | `gh` subprocess (`gh --json` output parsed with `std.json`) | `core/github.blood` |
| Config | TOML (upstream hot-reload in `app/`; `core` parses the scalar subset) | `app/config*.blood` |

Decisions taken with the user (Phase 0): native Blood UI (no webview),
git/gh as subprocesses, Linux+Windows parity from Phase 1, SSH + plugins
included from the design.

## Why vendor `apps/bterm`?

Upstream Blood ships a complete multi-window/tab/split terminal
(`apps/bterm`, ~27k lines, MIT). Rewriting it would be slower and worse.
Torca vendors it at the v0.0.25 tag as `app/` (namespace still `bterm`;
rebranding is a tracked later task) and adds value where upstream stops:

- `core/` (`orbitcore`): git/gh/shell/config logic, pure parsers + subprocess
  wrappers, fully testable headless.
- Phase 3: Git panel inside the bterm chrome (Ctrl+Shift+G).
- Phase 4: GitHub panel (issues/PRs, checkout) via `core/github`.

## Module map (`core/`)

- `git.blood` — porcelain-v1 status, branches, `%H|%s|%an` log, worktree
  porcelain parsers; argument builders for worktree add / checkout / commit /
  status / log; `run_git` (30 s budget, status-as-data).
- `github.blood` — `GhIssue`/`GhPr` JSON decoding (`isDraft` rename),
  list/create/close/checkout argument builders, `gh_available`,
  `gh_authenticated` (exit status only; credentials never read or printed).
- `shell.blood` — Windows `pwsh > powershell > cmd`, Unix `$SHELL > zsh >
  bash > sh`; minimal config parser; SSH seam (`ssh` subprocess inside the
  PTY — no in-process SSH protocol, no new crypto surface); plugin seam
  (capability names frozen: `terminal.read`, `terminal.write`, `git.read`,
  `ui.notify`; loader/trust deferred).

## Known gaps (honest list)

- **Windows build blocked upstream (CI, 2026-12-27):** on `windows-latest`,
  Blood's MSVC link path refuses `ui.desktop`'s `win/desktop_win.c`:
  "inline assembly keyword `__asm__` is not allowed on MSVC x86 targets".
  `blood check` and core tests pass on Windows; the app binary build is
  non-blocking in CI until upstream fixes the MSVC target.
- **Renderer root cause (found & fixed locally):** `pkg/ui` selects its real
  FreeType/HarfBuzz text implementation only when `__has_include(<hb.h>)`
  succeeds (`UI_LINUX_HAS_TEXT`); otherwise it compiles a stub
  `ui_text_create()` that returns NULL and every renderer build fails with
  `could not build the renderer`. The include path needs
  `-I/usr/include/harfbuzz` (and `-I/usr/include/freetype2` for ft2build.h).
  With headers extracted from `.deb`s into `/tmp/devroot` (no installs) plus
  those `-I` flags, both upstream `ui.smoke --headless-render` and Torca
  `--demo --screenshot` render correctly on the live X11 desktop
  (`docs/demo.png`). The CI screenshot job carries the same fix and remains
  best-effort under xvfb/weston (no GPU surface there).
- Git/GitHub operations are library-complete and parser-tested; the in-app
  panels (Phase 3/4) are not yet wired into `app/chrome.blood`.
- Upstream `apps/bterm` internal namespace/product name is still `bterm`;
  the binary is shipped as `torca`.

## Testing

Tests run from Phase 1 and on every change:

```sh
blood check && blood test   # 165 tests: upstream app + orbitcore (incl. panel tests)
```

## Roadmap

- Phase 1 (done): scaffold, vendored terminal, core library, tests green.
- Phase 2: multi-terminal polish inside Torca (workspaces, session restore).
- Phase 3: Git panel (status/diff/log/worktrees + operations).
- Phase 4: GitHub panel (issues/PRs, checkout, notifications).
- Phase 5: themes/palette polish, packaging (MSI/portable .exe, AppImage/.deb),
  Windows CI build, SSH remote panes, plugin loader.
