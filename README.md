# Torca

Desktop terminal for programmers, written in [Blood](https://github.com/anomalyco/blood)
(0.0.25): embedded native PTY shells, multi-tab/split panes, deep Git integration,
and GitHub via the `gh` CLI. Windows + Linux.

> Status: Phase 3 done (terminal + Git/GitHub panels); Phase 4 panels polish next. The terminal core is vendored from upstream Blood
> `apps/bterm` (MIT, see `LICENSE.bterm`) with Torca's own `core` library on top.

## Why Torca

- **Real PTY, real shells.** Linux: `forkpty`-style PTY (`posix_openpt`, `setsid`).
  Windows: ConPTY. Default shell: Windows `pwsh > powershell > cmd`;
  Linux `$SHELL > zsh > bash > sh`.
- **Full VT emulation** (`pkg/vt`): ANSI 16/256/truecolor, Unicode/emoji, selection,
  copy/paste, configurable scrollback, search, hyperlinks, Kitty graphics.
- **Multi-terminal:** tabs, horizontal/vertical splits, workspaces, command palette,
  themes (42 built-in upstream), TOML config with hot-reload.
- **Git panel (Phase 3, done):** Ctrl+Shift+G toggles a side panel with status
  (staged/unstaged/untracked), branches and worktrees, refreshed from the
  `git` subprocess on open, plus Stage-all/Refresh buttons. Outside a repo it
  says `not a git repository` instead of crashing. Commit/branch-switch UI
  actions are the next slice.
- **GitHub via `gh` (in progress, `core/github.blood`):** auth detection, issues/PRs
  as JSON, checkout. No `gh` → features disable cleanly.

![Torca demo](docs/demo.png)

## Shortcuts

| Shortcut | Action |
|---|---|
| Ctrl+Shift+T | New terminal |
| Ctrl+Shift+W | Close terminal |
| Ctrl+Shift+D | Split vertical |
| Ctrl+Shift+E | Split horizontal |
| Ctrl+Shift+P | Command palette |
| Ctrl+Shift+G | Git panel
| Ctrl+Shift+H | GitHub panel |

## Build

Requires Blood 0.0.25 (`blood --version`), Clang 16+, and on Linux the usual
GUI dev headers for `pkg/ui`.

```sh
blood check
blood test            # full suite (app + core), run every phase
blood build --dev bterm.main -o torca
./torca --version
./torca               # interactive terminal
./torca --demo        # static ANSI showcase
```

Windows: `blood build --target windows-x64 bterm.main -o torca.exe`
(requires a Windows SDK on the host/CI — see `docs/ARCHITECTURE.md`).

## Layout

```
app/     vendored bterm host (multi-window/tab/split UI) — namespace bterm
core/    orbitcore library: git, github, shell, config (headless-testable)
docs/    architecture + roadmap
odd/     ODD feature tracking (specs, tasks, log)
```

External runtime dependencies: `git` (required), `gh` (optional). Everything
else is compiled into one native binary.

## License

MIT. Vendored upstream code retains its notice in `LICENSE.bterm`;
see `LICENSE`.
