#!/usr/bin/env bash
# Push the agent config in this repo to one branch of the agent, then run the
# agent's attached tests against that branch. Exits non-zero if a test fails.
#
#   scripts/release.sh <branch> <description>
#
# <branch> is "staging" for pull requests and "Main" for merges. The same file
# is pushed to both, so what was tested on staging is what goes live.
set -euo pipefail
branch="$1"; desc="$2"
EL="${ELEVENLABS_BIN:-elevenlabs}"
PY=python3; "$PY" -c "" 2>/dev/null || PY=python

agent_id="$("$PY" -c 'import json;print(json.load(open("agents.json"))["agents"][0]["id"])')"
tests="$("$PY" -c 'import json;print(json.dumps([{"test_id":t["id"]} for t in json.load(open("tests.json"))["tests"]]))')"

branch_id="$("$EL" agents branches list --agent-id "$agent_id" --format json \
  --query "results[?name=='$branch'].id | [0]" | tr -d '"[:space:]')"
[ -n "$branch_id" ] && [ "$branch_id" != "null" ] || { echo "no branch named '$branch' on $agent_id" >&2; exit 2; }

"$EL" tests push
"$EL" agents push --agent "$agent_id" --branch "$branch" --version-description "$desc"

run_id="$("$EL" agents run_tests --agent-id "$agent_id" --branch-id "$branch_id" \
  --tests "$tests" --format json --query id | tr -d '"[:space:]')"
echo "test run $run_id on branch $branch ($branch_id)"

for _ in $(seq 1 60); do
  out="$("$EL" agents tests invocations get --test-invocation-id "$run_id" --format json \
    --query "test_runs[].[test_name, status]")"
  if ! grep -q '"pending"' <<<"$out"; then break; fi
  sleep 5
done

"$PY" - "$out" <<'PY'
import json, sys
runs = json.loads(sys.argv[1])
bad = [n for n, s in runs if s != "passed"]
for n, s in runs:
    print(("PASS " if s == "passed" else "FAIL ") + n + ("" if s == "passed" else f" ({s})"))
sys.exit(1 if bad or not runs else 0)
PY
