# A RunPod image that starts with the HOI4 portrait nodes, their Python packages and the four workflows already in
# place, so a Pod needs no install step. Only the model files are fetched when the Pod starts (see
# scripts/runpod_prepare.sh), because they are far larger than the rest of the image.
#
# Base: RunPod's official ComfyUI image. Its start script copies /opt/comfyui-baked to
# /workspace/runpod-slim/ComfyUI and runs ComfyUI from a venv that sees the image's system packages.
ARG BASE_IMAGE=runpod/comfyui:4.0.0-comfyuiv0.45.0-cuda12.8
FROM ${BASE_IMAGE}

# Links the published package to this repository, which lets the workflow token publish it and makes it public with
# the repository.
LABEL org.opencontainers.image.source="https://github.com/hoops-mccann-dev/comfyui-hoi4-portraits"
LABEL org.opencontainers.image.description="ComfyUI with the HOI4 portrait nodes and workflows built in, for RunPod Pods"
LABEL org.opencontainers.image.licenses="MIT"

ENV HOI4_PORTRAITS_ROOT=/opt/hoi4-portraits
COPY models.json pyproject.toml ${HOI4_PORTRAITS_ROOT}/
COPY scripts/ ${HOI4_PORTRAITS_ROOT}/scripts/
COPY workflows/ ${HOI4_PORTRAITS_ROOT}/workflows/
COPY backgrounds/ ${HOI4_PORTRAITS_ROOT}/backgrounds/
COPY custom_nodes/ ${HOI4_PORTRAITS_ROOT}/custom_nodes/
COPY docs/assets/examples/source_portrait.jpg ${HOI4_PORTRAITS_ROOT}/source_portrait.jpg
COPY docker/runpod/entrypoint.sh ${HOI4_PORTRAITS_ROOT}/docker/

# The same install as a Pod started from RunPod's image with scripts/runpod_boot.sh, done once at build time.
RUN set -eux; \
    chmod +x "${HOI4_PORTRAITS_ROOT}"/scripts/*.sh "${HOI4_PORTRAITS_ROOT}"/docker/*.sh; \
    "${HOI4_PORTRAITS_ROOT}/scripts/runpod_boot.sh" --install-only; \
    rm -rf /root/.cache/pip

ENTRYPOINT ["/usr/bin/tini", "-s", "-g", "--", "/opt/hoi4-portraits/docker/entrypoint.sh"]
