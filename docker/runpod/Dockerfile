# A RunPod image that starts with the HOI4 portrait nodes, their Python packages and the four workflows already in
# place, so a Pod needs no install step. Only the model files are fetched when the Pod starts (see
# docker/runpod/prepare.sh), because they are far larger than the rest of the image.
#
# Base: RunPod's official ComfyUI image. Its start script copies /opt/comfyui-baked to
# /workspace/runpod-slim/ComfyUI and runs ComfyUI from a venv that sees the image's system packages.
ARG BASE_IMAGE=runpod/comfyui:4.0.0-comfyuiv0.45.0-cuda12.8
FROM ${BASE_IMAGE}

# Links the published package to this repository, which lets the workflow token publish it and makes it public with
# the repository.
LABEL org.opencontainers.image.source="https://github.com/klimPaskov/comfyui-hoi4-portraits"
LABEL org.opencontainers.image.description="ComfyUI with the HOI4 portrait nodes and workflows built in, for RunPod Pods"
LABEL org.opencontainers.image.licenses="MIT"

ENV HOI4_PORTRAITS_ROOT=/opt/hoi4-portraits
COPY models.json pyproject.toml ${HOI4_PORTRAITS_ROOT}/
COPY scripts/ ${HOI4_PORTRAITS_ROOT}/scripts/
COPY workflows/ ${HOI4_PORTRAITS_ROOT}/workflows/
COPY backgrounds/ ${HOI4_PORTRAITS_ROOT}/backgrounds/
COPY custom_nodes/ ${HOI4_PORTRAITS_ROOT}/custom_nodes/
COPY docs/assets/examples/source_portrait.jpg ${HOI4_PORTRAITS_ROOT}/source_portrait.jpg
COPY docker/runpod/prepare.sh docker/runpod/entrypoint.sh ${HOI4_PORTRAITS_ROOT}/docker/

# The image's interpreter is Debian's, which refuses a plain pip install (PEP 668). Packages go into the system
# site-packages that the ComfyUI venv reads, held to the versions the image pins so its PyTorch stack stays as built.
ENV PIP_BREAK_SYSTEM_PACKAGES=1
RUN set -eux; \
    PY=/usr/bin/python3.12; \
    cd "${HOI4_PORTRAITS_ROOT}"; \
    CONSTRAINT=""; \
    if [ -f /opt/comfyui-runtime-constraints.txt ]; then CONSTRAINT="-c /opt/comfyui-runtime-constraints.txt"; fi; \
    $PY -m pip install --no-cache-dir $CONSTRAINT -r custom_nodes/hoi4_portraits/requirements.txt -r scripts/requirements-download.txt; \
    PIP_CONSTRAINT=/opt/comfyui-runtime-constraints.txt $PY scripts/install_custom_node_packs.py --comfyui-root /opt/comfyui-baked; \
    $PY scripts/install_workflows.py --comfyui-root /opt/comfyui-baked; \
    chmod +x docker/*.sh; \
    rm -rf /root/.cache/pip

ENTRYPOINT ["/usr/bin/tini", "-s", "-g", "--", "/opt/hoi4-portraits/docker/entrypoint.sh"]
