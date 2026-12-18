#!/bin/bash
# Started by runpod_boot.sh on every Pod start: waits for the base image to put ComfyUI in place, writes the chosen model into the four
# workflows and downloads the model files. Progress goes to a status file that ComfyUI serves at
# /api/userdata/hoi4_portraits_status.log, so a program driving the Pod can follow it. Its last line is
# "READY" when the Pod can make portraits, or "FAILED: <reason>".
#
# Settings (Pod environment):
#   HOI4_PORTRAITS_VARIANT   fp8 (default), gguf or full
#   HOI4_PORTRAITS_GGUF      the GGUF quantization, default Q5_K_M (used with gguf only)
#   HF_TOKEN                 needed for fp8 and full, not for gguf
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMFY_ROOT="${COMFYUI_ROOT:-/workspace/runpod-slim/ComfyUI}"
VARIANT="${HOI4_PORTRAITS_VARIANT:-fp8}"
QUANT="${HOI4_PORTRAITS_GGUF:-Q5_K_M}"
PY=/usr/bin/python3.12
[ -x "$PY" ] || PY="$(command -v python3)"
STATUS_DIR="$COMFY_ROOT/user/default"
STATUS="$STATUS_DIR/hoi4_portraits_status.log"
STARTED=$(date +%s)

say() {
  local line
  line="$(date -u +%H:%M:%S) +$(( $(date +%s) - STARTED ))s $*"
  echo "$line"
  [ -d "$STATUS_DIR" ] && echo "$line" >> "$STATUS"
}
fail() {
  say "FAILED: $*"
  exit 1
}

# 1. The base image copies ComfyUI from /opt/comfyui-baked on start. Wait for the copy, and for the workflows in it.
for _ in $(seq 1 600); do
  [ -f "$COMFY_ROOT/main.py" ] && [ "${HOI4_PORTRAITS_INSTALL_FAILED:-0}" = 1 ] && break
  [ -f "$COMFY_ROOT/main.py" ] && [ -f "$COMFY_ROOT/user/default/workflows/hoi4_portraits/hoi4_portrait_source.api.json" ] && break
  sleep 1
done
[ -f "$COMFY_ROOT/main.py" ] || { echo "ComfyUI never appeared at $COMFY_ROOT"; exit 1; }
mkdir -p "$STATUS_DIR"
: > "$STATUS"
say "ComfyUI is in place at $COMFY_ROOT"
if [ "${HOI4_PORTRAITS_INSTALL_FAILED:-0}" = 1 ]; then
  tail -n 15 /tmp/hoi4-boot.log 2> /dev/null | while IFS= read -r line; do say "install: $line"; done
  fail "the portrait nodes could not be installed (the lines above are the end of the install log)"
fi

case "$VARIANT" in
  gguf | fp8 | full) ;;
  *) fail "unknown model variant '$VARIANT' (use gguf, fp8 or full)" ;;
esac

# 2. The chosen model goes into the editor and API workflows, as on a local install.
VARIANT_ARGS=(--comfyui-root "$COMFY_ROOT" --variant "$VARIANT")
[ "$VARIANT" = gguf ] && VARIANT_ARGS+=(--gguf-quants "$QUANT")
$PY "$ROOT/scripts/apply_variant.py" "${VARIANT_ARGS[@]}" >> /tmp/hoi4-prepare.log 2>&1 || fail "apply_variant.py failed"
say "workflows set to $VARIANT${VARIANT:+ }$([ "$VARIANT" = gguf ] && echo "$QUANT")"

# 3. The model files, onto the Pod's own disk. HOI4_PORTRAITS_SKIP_MODELS=1 skips them (the image's start check).
if [ "${HOI4_PORTRAITS_SKIP_MODELS:-0}" = 1 ]; then say "model download skipped"; say "READY"; exit 0; fi
say "downloading the models"
$PY "$ROOT/scripts/download_models.py" "${VARIANT_ARGS[@]}" >> /tmp/hoi4-prepare.log 2>&1 || fail "download_models.py failed, see /tmp/hoi4-prepare.log on the Pod"
BYTES=$(du -sb "$COMFY_ROOT/models" 2> /dev/null | cut -f1)
say "models in place (${BYTES:-0} bytes under models/)"
say "READY"
