#!/bin/bash
# Runs the checks in tests/ on a Mac that has LÖVE but no LuaJIT. It never opens LÖVE:
# it only borrows the Lua inside it (tools/check/run.py), so no icons jump in the Dock.
#   bash tools/run_tests.sh              every check, four at a time
#   bash tools/run_tests.sh market bees  only tests/market.lua and tests/bees.lua
cd "$(dirname "$0")/.." || exit 1
for l in "$HOME/Applications/love.app" /Applications/love.app; do
  [ -d "$l/Contents/Frameworks/Lua.framework" ] && export LOVE_APP="$l" && break
done
[ -n "$LOVE_APP" ] || { echo "LÖVE isn't installed in Applications."; exit 1; }
export OUT; OUT=$(mktemp -d)
one() {
  python3 tools/check/run.py "$LOVE_APP" "tests/$1.lua" > "$OUT/$1" 2>&1
  code=$?
  if [ $code -eq 0 ] && ! grep -qE '^(FAIL|ERROR)' "$OUT/$1"; then echo "ok    $1"
  else echo "FAILED $1"; grep -E '^(FAIL|ERROR)' -A4 "$OUT/$1" | head -8; [ $code -ne 0 ] && tail -3 "$OUT/$1"; fi
}
export -f one
if [ $# -gt 0 ]; then names="$*"; else names=$(cd tests && ls *.lua | sed 's/\.lua$//'); fi
printf '%s\n' $names | xargs -P 4 -I{} bash -c 'one {}' | sort > "$OUT/summary"
cat "$OUT/summary"
echo "$(grep -c '^ok' "$OUT/summary") passed, $(grep -c '^FAILED' "$OUT/summary") failed"
! grep -q '^FAILED' "$OUT/summary"
