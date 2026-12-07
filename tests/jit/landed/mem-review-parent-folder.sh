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

# A cloud session with several repositories starts in a non-git parent folder: the review asks for each one's memory.
mkdir -p "$work/parent"; git init -q "$work/parent/demo"; git init -q "$work/parent/other"
out="$(cd "$work/parent" && HOME="$work/h" node "$memjs" stop <<<"$(st false p1 "$(tx p1 25)" "$work/parent")")"
grep -q '"block"' <<<"$out" || fail "a multi-repository session with real work was not asked to save what it learned"
grep -q 'Claude/memory/demo/' <<<"$out" || fail "the review from a parent folder did not name demo's memory"
grep -q 'Claude/memory/other/' <<<"$out" || fail "the review from a parent folder did not name other's memory"
echo ok
