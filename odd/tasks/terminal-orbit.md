# terminal-orbit — desktop terminal for programmers (Blood)

Specs are quoted verbatim from the user's request. Tasks link S# only; read until ## Log.

## Specs
- S1 "una terminal embebida nativa (no un wrapper de cmd/powershell/bash externo por defecto, sino con backend propio)"
- S2 "Debe ejecutar shell del sistema: Windows: PowerShell / CMD / WSL — Linux: bash / zsh / sh"
- S3 "Soporte para PTY (pseudo-terminal) para permitir programas interactivos (vim, htop, ssh, etc.)"
- S4 "Renderizado de terminal con soporte para: Colores ANSI 16/256/truecolor; Unicode y emojis; Selección y copiado/pegado; Scrollback buffer configurable"
- S5 "Pestañas (tabs) y/o paneles divididos (split horizontal y vertical). Layouts guardables y restaurarles entre sesiones."
- S6 "Panel lateral con estado del repositorio: Rama actual y ramas disponibles; Cambios staged/unstaged/untracked; Diff visual de archivos; Log de commits"
- S7 "Operaciones: commit, push, pull, fetch, merge, rebase, stash; Crear, cambiar, borrar, renombrar ramas; Worktrees: crear, listar, eliminar y cambiar entre worktrees con un clic"
- S8 "Detección automática de gh instalado y autenticado (gh auth status)."
- S9 "Listado de issues del repositorio (abiertas/cerradas, filtros, labels). Listado de Pull Requests (abiertas, en review, mergeadas). Crear, comentar y cerrar issues/PRs desde la interfaz. Visualizar y checkout de PRs (gh pr checkout)."
- S10 "Sesiones persistentes: reconectar al estado previo al cerrar la app. Paleta de comandos (estilo VS Code / Raycast). Configuración en archivo (TOML/YAML) y/o UI. Detección de proyecto al abrir carpeta (auto-init git si aplica). Búsqueda global en scrollback. Tema claro/oscuro y temas personalizables."
- S11 "Ctrl+Shift+T: nueva terminal; Ctrl+Shift+W: cerrar terminal; Ctrl+Shift+D: split vertical; Ctrl+Shift+E: split horizontal; Ctrl+Shift+P: paleta de comandos; Ctrl+Shift+G: panel Git"
- S12 "Arranque rápido (< 500 ms en abrir terminal). Consumo de RAM razonable (< 100 MB base)."
- S13 "git (obligatorio); gh (opcional, features GitHub se desactivan si no está); Ninguna dependencia pesada de runtime (compilado nativo)."
- S14 "Lenguaje principal: Blood (ya instalado en el entorno)."
- S15 "Windows primero, Linux primero, o paridad desde el inicio?" -> decided: parity from Fase 1.
- S16 "¿Blood tiene bindings maduros para GUI/PTY? Si no, ¿aceptas un webview embebido como capa de UI?" -> decided: native Blood ui/ui.terminal, no webview.
- S17 "¿Necesitas features extras como SSH remoto, sesiones tmux-like persistentes, o plugins?" -> decided: SSH + plugins included from the design (SSH as `ssh` subprocess inside the PTY; plugins as seams frozen early, loader deferred).

## Tasks
- T1 Scaffold workspace + vendor bterm v0.0.25 (MIT, apps/bterm) as app/; baseline check/test/build. Links S1-S5,S14. Route: inline. Commit: none yet (not a git repo).
- T2 core/git module: status/branches/log/worktrees parse + subprocess wrappers + tests. Links S6,S7,S13. Route: inline.
- T3 core/github module: gh detection + issues/PRs JSON parse + command builders + tests. Links S8,S9,S13. Route: inline.
- T4 core/shell+config: shell detection Win/Linux, minimal config parse + tests. Links S2,S10. Route: inline.
- T5 UI Git panel (Ctrl+Shift+G) + GitHub panel (Ctrl+Shift+H) in app chrome, wired to orbitcore. Links S6,S8,S11. Route: inline. Done: toggle+refresh+Stage all; commit-dialog/branch-click deferred. CI: ubuntu+windows workflows.
- T6 Docs: README, architecture, user guide, CHANGELOG, roadmap. Links S11,S12. Route: inline.
- T7 Windows build/packaging verification. Links S13,S15. Route: blocked on Windows SDK host/CI (see Log).

## Log
- L1 User request (verbatim, abridged to its objective lines): "Desarrollar una aplicación de escritorio multiplataforma (Windows y Linux) que funcione como manejador de terminales nativas, diseñada específicamente para programadores, con integración profunda de Git y GitHub, escrita en el lenguaje Blood." Full functional/technical/UX/deliverables/phases text in the originating prompt of this session.
- L2 Fase 0 evidence (Blood 0.0.25): pkg/pty real PTY (posix_openpt/setsid/TIOCSWINSZ; Windows ConPTY), pkg/vt full emulator, pkg/ui native GUI, pkg/ui.terminal pane (needs caps+grants), pkg/git early read-only (insufficient for write ops -> git/gh subprocess). Verifier gentle-ai-verify: claims MET with naming fixes (std.sys.spawn_io; pkg/git reads but does not manage worktrees).
- L3 Key discovery: upstream Blood repo ships apps/bterm (~27k lines, MIT) implementing multi-window/tab/split PTY terminal, palette, themes, TOML config. Decision: vendor it as the terminal/UI base; terminal-orbit adds core/git, core/github, shell/config, Git panel, SSH seams. Vendored standalone in /tmp/bterm-test: blood check ok, blood test 149/149 passed (before copying into this repo).
- L4 Windows cross-build: `blood build --target windows-x64` accepted, reached native link, failed only on missing host Windows SDK libs (kernel32.lib etc. via lld-link). Windows link UNPROVEN on this machine.

- L5 Repo: public GitHub repo "torca" (XxLXx2211/torca), tests from Phase 1 (165/165 at panels slice).
- L6 CI root cause: Blood tarball must keep `blood` beside `std-store/`; copying only the binary leaves std unbound in fresh runners. Fixed in workflow install steps.
