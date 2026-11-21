#!/bin/sh
# A set of eyes that blinks every few seconds, for the `eyes` widget.
#
# This is the frame-swap animation pattern: the widget's icon path is a template
# (`../assets/eyes-{{frame}}.svg`), this script decides the frame, and the value
# changing is what triggers the repaint. No script → no frames; no frames → no
# animation. That is the whole mechanism — no second renderer, no SMIL.
#
# State lives in a file, because a script is a function of its inputs, not the
# previous run:
#     <runs-since-last-blink> <phase>
#
# Rate: `interval = 0.25`, so one run is 250 ms. A blink is closed (1 run) then
# half (1 run) then open — 500 ms of lid movement, then a pause of 2.5-5 s.
#
# There is no sub-second clock in POSIX sh, so the pause is counted in runs
# rather than seconds; that is also why the interval belongs to the widget and is
# not read here. BLINK_EVERY overrides the random pause (runs), for tests.

set -u
STATE="${XDG_CACHE_HOME:-$HOME/.cache}/stratum/eyes.state"
mkdir -p "$(dirname "$STATE")" 2>/dev/null

runs=0
phase=open
if [ -r "$STATE" ]; then
    read -r runs phase <"$STATE" || true
fi
case "${runs:-0}" in '' | *[!0-9]*) runs=0 ;; esac

save() { printf '%s %s\n' "$runs" "$phase" >"$STATE" 2>/dev/null; }

# Mid-blink: the lid is closing, show the half frame, then be open again.
if [ "$phase" = opening ]; then
    runs=0
    phase=open
    save
    echo "frame=half"
    exit 0
fi

runs=$((runs + 1))
limit="${BLINK_EVERY:-$((10 + $(awk 'BEGIN { srand(); print int(rand() * 10) }')))}"

if [ "$runs" -ge "$limit" ]; then
    runs=0
    phase=opening
    save
    echo "frame=closed"
else
    save
    echo "frame=open"
fi
