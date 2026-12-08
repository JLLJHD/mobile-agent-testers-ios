#!/usr/bin/env bash
# Drive an installed simulator app from a local Codex chat. Each command returns
# a screenshot and the accessibility tree with tap coordinates in points.
set -euo pipefail

if [[ $# -lt 4 ]]; then
  echo "Usage: bash $0 <simulator-udid> <bundle-id> <persona> <start|screen|tap|type|scroll|swipe|back|enter|relaunch> [args...]" >&2
  exit 2
fi
export UDID="$1" APP_ID="$2"
persona=$3
action=$4
shift 4
uuid='^[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}$'
if [[ ! $UDID =~ $uuid || ! $APP_ID =~ ^[[:alnum:]-]+(\.[[:alnum:]-]+)+$ || ! $persona =~ ^[[:alnum:]_-]+$ ]]; then
  echo "Expected a simulator UUID, a bundle identifier and a persona id." >&2
  exit 2
fi

command -v axe >/dev/null || { echo "AXe must be on PATH." >&2; exit 1; }
python3 -c 'from PIL import Image' || { echo "Install Pillow for python3." >&2; exit 1; }
scripts=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$scripts/../.." && pwd)
session="$repo/runs/local-codex/$APP_ID/$UDID"
export RUNNER_TEMP="$session/tmp"
mkdir -p "$RUNNER_TEMP" "$session/results/$persona"
cd "$session"

case "$action" in
  start)
    xcrun simctl bootstatus "$UDID" -b >/dev/null
    xcrun simctl launch "$UDID" "$APP_ID" >/dev/null ;;
  screen) ;;
  tap|scroll|swipe|back|enter|relaunch)
    bash "$scripts/gesture.sh" "$action" "$@" ;;
  type)
    python3 "$scripts/type.py" "${1:?Pass text to type into the focused field}" ;;
  *) echo "Unknown local simulator action: $action" >&2; exit 2 ;;
esac

stamp=$(python3 -c 'import time; print(time.time_ns())')
python3 "$scripts/screen.py" "$session/results/$persona" "$stamp"
