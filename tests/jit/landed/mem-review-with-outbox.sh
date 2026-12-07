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

# One stop with a proposal still in the outbox AND real work: a single JSON block that both names the
# proposal's repository folder and asks for the review of this repository's memory.
git init -q "$work/demo"
ob="$work/h/.outerpale-mem/outbox"; mkdir -p "$ob"
printf -- '---\nname: "x"\nrepo: "other"\n---\nx\n' > "$ob/20261127T1100-x.md"
out="$(cd "$work/demo" && HOME="$work/h" node "$memjs" stop <<<"$(st false s1 "$(tx s1 25)" "$work/demo")")"
node -e 'const o=JSON.parse(process.argv[1]); if(o.decision!=="block"||typeof o.reason!=="string") process.exit(1)' "$out" || fail "the stop output was not one JSON block: $out"
grep -q '1 memory proposal' <<<"$out" || fail "the outbox proposal was dropped when the review was also due"
grep -q 'Claude/memory/other/' <<<"$out" || fail "the outbox block no longer names the proposal's repository folder"
grep -q 'Claude/memory/demo/' <<<"$out" || fail "the review was dropped when an outbox proposal was also pending"
echo ok
