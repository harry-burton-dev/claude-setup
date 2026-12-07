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

# Work is counted in tool calls, not tool results or text that merely mentions tool_use: 15 calls with their
# 15 results is a short session for both plugins; bad input prints nothing and exits 0.
git init -q "$work/demo"
f="$work/tx.jsonl"; : > "$f"
for _ in $(seq 15); do
  printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_1","name":"Read","input":{}}]}}\n' >> "$f"
  printf '{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"toolu_1","content":"saw \\"type\\":\\"tool_use\\" here"}]}}\n' >> "$f"
done
for js in "$memjs" "$memg"; do
  [ -z "$(cd "$work/demo" && HOME="$work/h" node "$js" stop <<<"$(st false k1 "$f" "$work/demo")")" ] || fail "$(basename "$js"): tool results were counted as work"
  for bad in 'not json' 'null' '{"session_id":"k2","transcript_path":"/nonexistent/x.jsonl"}' "{\"session_id\":\"k3\",\"transcript_path\":\"$work\"}" '{"session_id":{"a":1},"transcript_path":[1]}'; do
    out="$(cd "$work/demo" && HOME="$work/h" node "$js" stop <<<"$bad" 2>&1)" || fail "$(basename "$js") exited non-zero on: $bad"
    [ -z "$out" ] || fail "$(basename "$js") printed on bad input $bad: $out"
  done
done
echo ok
