#!/usr/bin/env bash

set -euo pipefail

./install_app.sh apps/local-path-provisioner
./install_app.sh apps/gitea
./install_app.sh apps/argocd
