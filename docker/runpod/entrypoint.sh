#!/bin/bash
# The nodes are already in this image, so runpod_boot.sh skips the install, starts the model preparation and runs the
# base image's own start script.
set -u
exec "${HOI4_PORTRAITS_ROOT:-/opt/hoi4-portraits}/scripts/runpod_boot.sh"
