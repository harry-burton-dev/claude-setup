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

# The hook's input cwd says where the session is, even when the hook process runs somewhere else.
git init -q "$work/demo"; mkdir -p "$work/elsewhere"
out="$(cd "$work/elsewhere" && HOME="$work/h" node "$memjs" stop <<<"$(st false c1 "$(tx c1 25)" "$work/demo")")"
grep -q '"block"' <<<"$out" || fail "the review ignored the session's cwd from the hook input"
grep -q 'Claude/memory/demo/' <<<"$out" || fail "the review did not name the repository from the hook input's cwd"
echo ok
