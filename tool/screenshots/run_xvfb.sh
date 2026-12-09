#!/bin/bash
# Startet den Linux-Build von Volti unter Xvfb (Bildschirm :99): run_xvfb.sh <breite> <höhe>
# Danach: DISPLAY=:99 xdotool … zum Bedienen, DISPLAY=:99 import -window root bild.png zum Aufnehmen.
pkill -f "build/linux/x64/release/bundle/volti" 2>/dev/null; pkill Xvfb 2>/dev/null; sleep 1
Xvfb :99 -screen 0 ${1}x${2}x24 >/dev/null 2>&1 &
sleep 1
export DISPLAY=:99 LANG=de_CH.UTF-8 LC_ALL=de_CH.UTF-8
$(dirname "$0")/../../build/linux/x64/release/bundle/volti > /tmp/volti.log 2>&1 &
sleep 6
WID=$(xdotool search --onlyvisible --name . | head -1)
xdotool windowmove $WID 0 0 windowsize $WID $1 $2
sleep 2
