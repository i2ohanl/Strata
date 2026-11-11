#!/bin/zsh
# Builds Strata, stops any running copy safely, relaunches it in the background and prints its window id.
# A copy run from Xcode sits under lldb, which pauses it on a signal, so its debugserver is ended instead.
set -euo pipefail
cd "${0:A:h}/../Strata"

xcodebuild -project Strata.xcodeproj -scheme Strata -configuration Debug build -quiet
products=$(xcodebuild -project Strata.xcodeproj -scheme Strata -configuration Debug -showBuildSettings 2>/dev/null \
  | awk -F' = ' '/ BUILT_PRODUCTS_DIR /{print $2; exit}')
app="$products/Strata.app"

for pid in $(pgrep -x Strata); do
  parent_pid=$(ps -o ppid= -p "$pid" | tr -d ' ')
  if [[ $(ps -o comm= -p "$parent_pid") == *debugserver* ]]; then
    kill -TERM "$parent_pid"
  else
    kill -TERM "$pid"
  fi
done

for _ in {1..40}; do
  pgrep -x Strata >/dev/null || break
  sleep 0.25
done
if pgrep -x Strata >/dev/null; then
  echo "Strata is still running; not launching a second copy." >&2
  exit 1
fi

open -g "$app"

for _ in {1..40}; do
  window=$(swift -e 'import CoreGraphics
let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
if let w = windows.first(where: { $0["kCGWindowOwnerName"] as? String == "Strata" && $0["kCGWindowLayer"] as? Int == 0 }) { print(w["kCGWindowNumber"]!) }' 2>/dev/null)
  [[ -n $window ]] && break
  sleep 0.25
done

echo "app: $app"
echo "pid: $(pgrep -x Strata)"
echo "window: ${window:-none}"
