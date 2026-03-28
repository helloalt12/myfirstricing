#!/bin/bash
CACHE="$HOME/.cache/dominant_color"
LOCK="/tmp/ff_running.lock"

run_fastfetch() {
  [ -f "$LOCK" ] && return
  touch "$LOCK"
  printf '\033[2J\033[3J\033[H'
  /usr/bin/fastfetch
  rm -f "$LOCK"
}

run_fastfetch

while inotifywait -q -e close_write "$CACHE" >/dev/null 2>&1; do
  sleep 0.2
  run_fastfetch
done
