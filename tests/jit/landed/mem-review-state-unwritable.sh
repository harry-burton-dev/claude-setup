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

# If the review's count can't be saved, the existing outbox check must still hold: block, naming the folder.
git init -q "$work/demo"
for p in "$memjs:.outerpale-mem:memory proposal" "$memg:.outerpale-mem-global:global memory proposal"; do
  js="${p%%:*}"; rest="${p#*:}"; dir="${rest%%:*}"; words="${rest#*:}"
  h="$work/h-$dir"; mkdir -p "$h/$dir/outbox"
  printf -- '---\nname: "x"\nrepo: "other"\n---\nx\n' > "$h/$dir/outbox/20261127T1100-x.md"
  : > "$h/$dir/reviewed"                      # a file where the count's folder should go: the count can't be written
  out="$(cd "$work/demo" && HOME="$h" node "$js" stop <<<"$(st false u1 "$(tx u1 25)" "$work/demo")")" || fail "$(basename "$js") exited non-zero"
  grep -q '"block"' <<<"$out" || fail "$(basename "$js"): an unsaved review count lost the outbox block"
  grep -q "1 $words" <<<"$out" || fail "$(basename "$js"): the outbox proposal was not flagged when the review count couldn't be saved"
done
echo ok
