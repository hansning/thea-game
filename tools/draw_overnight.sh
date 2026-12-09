#!/bin/bash
# Keep Draw Things painting while Hans is away (Hans, 2026-12-09).
# Runs tools/draw_batch.py over every batch, plus a second version of each
# picture, in the background, with the Mac kept awake (caffeinate), so it
# carries on after the terminal or Claude's session closes. Finished
# pictures are skipped, so starting it again just carries on.
#   bash tools/draw_overnight.sh          start it
#   tail -f art_raw/draw_overnight.log    watch it
#   bash tools/draw_overnight.sh stop     stop it
# Needs: the Mac on and plugged in, Draw Things open with its API Server on.
cd "$(dirname "$0")/.." || exit 1
LOG=art_raw/draw_overnight.log
PIDFILE=art_raw/draw_overnight.pid
if [ "$1" = stop ]; then
  [ -f "$PIDFILE" ] && kill "$(cat "$PIDFILE")" 2>/dev/null && echo "Stopped." || echo "It wasn't running."
  rm -f "$PIDFILE"
  exit 0
fi
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "Already running (log: $LOG)."
  exit 0
fi
mkdir -p art_raw
echo "=== started $(date)" >> "$LOG"
# caffeinate -i: no idle sleep, -s: no sleep on power, -m: disk stays awake
nohup caffeinate -ims python3 tools/draw_batch.py --batch all --variants 2 --keep-going >> "$LOG" 2>&1 &
echo $! > "$PIDFILE"
echo "Started (log: $LOG)."
