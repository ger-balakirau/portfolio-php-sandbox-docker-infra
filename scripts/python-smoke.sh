#!/usr/bin/env sh
set -eu

python --version
python - <<'PY'
import os
print("Workspace:", os.getcwd())
PY
