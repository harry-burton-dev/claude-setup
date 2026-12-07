#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
memjs="$repo/plugins/outerpale-mem/hooks/mem.js"
memg="$repo/plugins/outerpale-mem-global/hooks/memg.js"
grep -q reviewed "$memjs" 2>/dev/null || { echo "no memory review in the outerpale-mem stop hook"; exit 77; }
fail() { printf 'FAIL: %s\n' "$*"; exit 1; }
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
# A transcript with $2 tool calls.
tx() { local f="$work/tx-$1.jsonl"; : > "$f"; for _ in $(seq "$2"); do printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_1","name":"Bash","input":{}}]}}\n' >> "$f"; done; printf '%s' "$f"; }
st() { printf '{"stop_hook_active":%s,"session_id":"%s","transcript_path":"%s","cwd":"%s"}' "$1" "$2" "$3" "$4"; }

# Both plugins' Stop hooks run at the same stop, sharing HOME and session id: each asks once, neither
# suppresses the other, and neither asks again on the stop that follows.
git init -q "$work/demo"
t="$(tx b1 25)"
run() { (cd "$work/demo" && HOME="$work/h" node "$1" stop <<<"$2"); }
a="$(run "$memjs" "$(st false b1 "$t" "$work/demo")")"; g="$(run "$memg" "$(st false b1 "$t" "$work/demo")")"
grep -q 'outerpale-mem:memory' <<<"$a" || fail "the repository review was not asked alongside the global one"
grep -q 'outerpale-mem-global:memory' <<<"$g" || fail "the global review was suppressed by the repository one at the same stop"
[ -z "$(run "$memjs" "$(st true b1 "$t" "$work/demo")")$(run "$memg" "$(st true b1 "$t" "$work/demo")")" ] || fail "a second stop in a row was held"
[ -z "$(run "$memjs" "$(st false b1 "$(tx b1 26)" "$work/demo")")$(run "$memg" "$(st false b1 "$(tx b1 26)" "$work/demo")")" ] || fail "a review was asked again with little new work"
echo ok
