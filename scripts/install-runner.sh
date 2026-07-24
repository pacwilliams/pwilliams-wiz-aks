#!/bin/bash
set -euo pipefail

GITHUB_URL="$1"
RUNNER_TOKEN="$2"
RUNNER_NAME="${3:-$(hostname)}"

id -u runner >/dev/null 2>&1 || useradd -m runner

mkdir -p /home/runner/actions-runner
cd /home/runner/actions-runner

curl -L \
  -o actions-runner-linux-x64-2.336.0.tar.gz \
  https://github.com/actions/runner/releases/download/v2.336.0/actions-runner-linux-x64-2.336.0.tar.gz

tar xzf actions-runner-linux-x64-2.336.0.tar.gz

chown -R runner:runner /home/runner/actions-runner

sudo -u runner ./config.sh \
  --url "$GITHUB_URL" \
  --token "$RUNNER_TOKEN" \
  --name "$RUNNER_NAME" \
  --labels "linux,azure" \
  --unattended \
  --ephemeral

sudo -u runner ./run.sh