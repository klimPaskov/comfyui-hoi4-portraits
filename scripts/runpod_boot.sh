#!/bin/bash
# Start command for a Pod on RunPod's official ComfyUI image (runpod/comfyui). Run from the unpacked RunPod archive.
#
#   1. installs the portrait nodes, the node packs they need and the four workflows into the image's own ComfyUI
#      (/opt/comfyui-baked), before ComfyUI starts, so no restart is needed;
#   2. starts the model download in the background (runpod_prepare.sh), which reports its progress in
#      user/default/hoi4_portraits_status.log under ComfyUI, ending in READY or FAILED;
#   3. hands over to the image's own start script, which copies ComfyUI to /workspace/runpod-slim/ComfyUI and starts it
#      behind its password proxy on port 8188.
#
# Settings (Pod environment): HOI4_PORTRAITS_VARIANT (fp8 default, gguf or full), HOI4_PORTRAITS_GGUF (Q5_K_M default),
# HF_TOKEN (needed for fp8 and full). With --install-only it does step 1 and stops (used to build an image).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BAKED="${COMFYUI_BAKED_DIR:-/opt/comfyui-baked}"
LOG=/tmp/hoi4-boot.log
PY=/usr/bin/python3.12
[ -x "$PY" ] || PY="$(command -v python3)"

install_into_image() {
  # The image's Python is Debian's, which refuses a plain pip install (PEP 668). Packages go into the system
  # site-packages that the ComfyUI venv reads, held to the versions the image pins so its PyTorch stack stays as built.
  export PIP_BREAK_SYSTEM_PACKAGES=1
  local constraint=()
  if [ -f /opt/comfyui-runtime-constraints.txt ]; then
    constraint=(-c /opt/comfyui-runtime-constraints.txt)
    export PIP_CONSTRAINT=/opt/comfyui-runtime-constraints.txt
  fi
  "$PY" -m pip install --no-cache-dir --quiet "${constraint[@]}" \
    -r "$HERE/custom_nodes/hoi4_portraits/requirements.txt" -r "$HERE/scripts/requirements-download.txt" &&
    "$PY" "$HERE/scripts/install_custom_node_packs.py" --comfyui-root "$BAKED" &&
    "$PY" "$HERE/scripts/install_workflows.py" --comfyui-root "$BAKED"
}

if [ "${1:-}" = "--install-only" ]; then
  install_into_image
  exit $?
fi

started=$(date +%s)
if [ -f "$BAKED/custom_nodes/hoi4_portraits/__init__.py" ]; then
  echo "portrait nodes already in the image" > "$LOG"
elif install_into_image > "$LOG" 2>&1; then
  echo "installed in $(( $(date +%s) - started ))s" >> "$LOG"
else
  echo "INSTALL FAILED, see above" >> "$LOG"
  export HOI4_PORTRAITS_INSTALL_FAILED=1
fi
setsid nohup /bin/bash "$HERE/scripts/runpod_prepare.sh" > /tmp/hoi4-prepare.log 2>&1 &
exec /start.sh
