#!/bin/bash
# Starts the model preparation in the background, then hands over to the base image's own start script.
set -u
setsid nohup /bin/bash "${HOI4_PORTRAITS_ROOT:-/opt/hoi4-portraits}/docker/prepare.sh" > /tmp/hoi4-prepare.log 2>&1 &
exec /start.sh
