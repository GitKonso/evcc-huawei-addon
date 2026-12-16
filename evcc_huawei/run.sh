#!/bin/sh
# Liest log_level aus den Add-on-Optionen und startet das offizielle evcc-Entrypoint
OPTS=/data/options.json
if [ -f "$OPTS" ]; then
LOG=$(grep -o '"log_level": *"[^"]*' "$OPTS" | grep -o '[^"]*$' || true)
if [ -n "$LOG" ]; then
export EVCC_LOG="$LOG"
echo "Log level: $LOG"
fi
fi
exec /app/entrypoint.sh "$@"
