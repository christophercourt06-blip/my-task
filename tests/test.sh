#!/bin/bash
set -uo pipefail

cd /app

mkdir -p /logs/verifier

CONFIG_PATH="$(dirname "$0")/config.json"
RUN_SCRIPT="$(dirname "$0")/run_script.sh"
PARSER="$(dirname "$0")/parser.py"

python - <<'PY_EOF'
import json
import os
import subprocess
import sys

with open(os.environ.get("CONFIG_PATH", "tests/config.json")) as f:
    config = json.load(f)

test_patch = config.get("test_patch", "")
if test_patch:
    proc = subprocess.run(
        ["git", "apply", "--whitespace=nowarn", "-"],
        input=test_patch,
        text=True,
        cwd="/app",
    )
    if proc.returncode != 0:
        sys.stderr.write("failed to apply test_patch\n")
        sys.exit(1)
PY_EOF
PATCH_RC=$?

if [ "$PATCH_RC" -ne 0 ]; then
    echo "0" > /logs/verifier/reward.txt
    exit 0
fi
export CONFIG_PATH

bash "$RUN_SCRIPT" > /tmp/run_output.txt 2>&1 || true

python "$PARSER" < /tmp/run_output.txt > /tmp/parsed_results.json

python - <<'PY_EOF'
import json
import os

with open(os.environ.get("CONFIG_PATH", "tests/config.json")) as f:
    config = json.load(f)

with open("/tmp/parsed_results.json") as f:
    results = json.load(f)

status_by_name = {r["name"]: r["status"] for r in results}

required = list(config.get("fail_to_pass", [])) + list(config.get("pass_to_pass", []))

reward = 1
for name in required:
    if status_by_name.get(name) != "passed":
        reward = 0
        break

with open("/logs/verifier/reward.txt", "w") as f:
    f.write(str(reward))
PY_EOF
