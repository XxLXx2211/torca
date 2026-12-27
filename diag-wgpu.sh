#!/usr/bin/env bash
# ============================================================
# Torca — diagnóstico wgpu renderer (Xorg + Intel Iris Xe)
# Uso: bash diag-wgpu.sh
# ============================================================
set -u
LOG=/tmp/torca-wgpu-diag
mkdir -p "$LOG"
echo "==> Logs en: $LOG"

# --- 0. Entorno ---
echo -e "\n=== 0. Entorno ===" | tee "$LOG/00-env.txt"
{
  uname -a
  echo "DISPLAY=$DISPLAY"
  echo "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<unset>}"
  echo "XDG_SESSION_TYPE=${XDG_SESSION_TYPE:-<unset>}"
  echo "WGPU_BACKEND=${WGPU_BACKEND:-<unset>}"
  which glxinfo >/dev/null && glxinfo -B 2>/dev/null | head -20 || echo "glxinfo no instalado"
  which vulkaninfo >/dev/null && vulkaninfo --summary 2>/dev/null | head -30 || echo "vulkaninfo no instalado"
} | tee -a "$LOG/00-env.txt"

# --- 1. Librerías enlazadas ---
echo -e "\n=== 1. ldd del binario ===" | tee "$LOG/01-ldd.txt"
{
  ldd ./torca 2>&1 | grep -Ei 'xcb|X11|xkb|vulkan|wgpu|wayland|freetype|harfbuzz|fontconfig' || echo "(nada matched)"
  echo "--- missing libs ---"
  ldd ./torca 2>&1 | grep -i 'not found' || echo "(ninguna lib faltante)"
} | tee -a "$LOG/01-ldd.txt"

# --- 2. Intento con backend OpenGL (workaround rápido) ---
echo -e "\n=== 2. WGPU_BACKEND=gl ===" | tee "$LOG/02-gl.txt"
timeout 15 env WGPU_BACKEND=gl ./torca --version 2>&1 | tee -a "$LOG/02-gl.txt"
echo "--- intento ventana (10s max) ---" | tee -a "$LOG/02-gl.txt"
timeout 10 env WGPU_BACKEND=gl ./torca --demo 2>&1 | tee -a "$LOG/02-gl.txt"
echo "exit_code=$?" | tee -a "$LOG/02-gl.txt"

# --- 3. Intento con backend Vulkan explícito ---
echo -e "\n=== 3. WGPU_BACKEND=vulkan ===" | tee "$LOG/03-vulkan.txt"
timeout 10 env WGPU_BACKEND=vulkan ./torca --demo 2>&1 | tee -a "$LOG/03-vulkan.txt"
echo "exit_code=$?" | tee -a "$LOG/03-vulkan.txt"

# --- 4. Log verbose de wgpu ---
echo -e "\n=== 4. RUST_LOG=wgpu_hal=debug ===" | tee "$LOG/04-wgpu-debug.txt"
timeout 15 env RUST_LOG=wgpu_hal=debug,wgpu_core=debug,blood=debug \
  ./torca --demo 2>&1 | tee -a "$LOG/04-wgpu-debug.txt"
echo "exit_code=$?" | tee -a "$LOG/04-wgpu-debug.txt"

# --- 5. Smoke test upstream (si existe) ---
echo -e "\n=== 5. smoke test upstream ===" | tee "$LOG/05-smoke.txt"
SMOKE_BIN=$(find . -maxdepth 4 -type f -name 'smoke*' -perm -u+x 2>/dev/null | head -1)
if [ -n "${SMOKE_BIN:-}" ]; then
  echo "smoke=$SMOKE_BIN" | tee -a "$LOG/05-smoke.txt"
  timeout 15 env RUST_LOG=wgpu_hal=debug "$SMOKE_BIN" --headless-render /tmp/smoke.png --frames 2 \
    2>&1 | tee -a "$LOG/05-smoke.txt"
  echo "exit_code=$?" | tee -a "$LOG/05-smoke.txt"
  [ -f /tmp/smoke.png ] && ls -la /tmp/smoke.png | tee -a "$LOG/05-smoke.txt"
else
  echo "(no se encontró binario smoke en el árbol)" | tee -a "$LOG/05-smoke.txt"
fi

# --- 6. Resumen ---
echo -e "\n=== 6. RESUMEN ===" | tee "$LOG/06-summary.txt"
{
  echo "Backend GL (--demo):   $(grep -c 'could not build the renderer' "$LOG/02-gl.txt") fallos"
  echo "Backend Vulkan:        $(grep -c 'could not build the renderer' "$LOG/03-vulkan.txt") fallos"
  echo "Errores de superficie: $(grep -ciE 'surface|create_surface|null' "$LOG/04-wgpu-debug.txt") menciones"
  echo "Frase clave:"
  grep -iE 'could not build the renderer|failed to open window|surface|X11|XCB' "$LOG/04-wgpu-debug.txt" | head -20
} | tee -a "$LOG/06-summary.txt"

echo -e "\n==> Listo. Pega el contenido de $LOG/ si quieres que lo interprete."