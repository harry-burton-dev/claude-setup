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

# The per-session count lives under the plugin's home (OUTERPALE_MEM_HOME / OUTERPALE_MEM_GLOBAL_HOME), never
# under ~/.claude (refused in cloud) or elsewhere in HOME; a session id can't steer the write out of it.
git init -q "$work/demo"; mkdir -p "$work/h"
t="$(tx e1 25)"
run() { (cd "$work/demo" && HOME="$work/h" OUTERPALE_MEM_HOME="$work/m" OUTERPALE_MEM_GLOBAL_HOME="$work/g" node "$1" stop <<<"$2"); }
grep -q '"block"' <<<"$(run "$memjs" "$(st false '../../../esc' "$t" "$work/demo")")" || fail "the repository review was not asked"
grep -q '"block"' <<<"$(run "$memg" "$(st false '../../../esc' "$t" "$work/demo")")" || fail "the global review was not asked"
[ -z "$(ls -A "$work/h")" ] || fail "the review wrote under HOME despite the home overrides: $(ls -A "$work/h")"
[ -n "$(ls -A "$work/m" 2>/dev/null)" ] || fail "the repository review kept no count under OUTERPALE_MEM_HOME"
[ -n "$(ls -A "$work/g" 2>/dev/null)" ] || fail "the global review kept no count under OUTERPALE_MEM_GLOBAL_HOME"
left="$(cd "$work" && find . -path ./m -prune -o -path ./g -prune -o -path ./h -prune -o -type f -newer "$t" -print)"
[ -z "$left" ] || fail "a session id wrote outside the plugins' homes: $left"
echo ok
