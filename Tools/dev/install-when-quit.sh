#!/bin/bash
# Development helper: installs build/Nokcanlaunch.app as soon as Nokcandu-Launcher quits, then opens it.
# If Nokcandu-Launcher is opened again before the install could start (it refuses while Nokcandu-Launcher runs), it waits for the
# next quit instead of giving up: a missed install once left an older build running unnoticed.
# Queue it with: launchctl submit -l nokcanlaunch.installwait -- /bin/bash Tools/dev/install-when-quit.sh
cd "$(dirname "$0")/../.."
for attempt in 1 2 3 4 5 6 7 8 9 10; do
  while pgrep -qx Nokcanlaunch; do sleep 3; done
  sleep 1
  if build/Nokcanlaunch.app/Contents/Resources/nokcandu-settings --install-app "$(pwd)/build/Nokcanlaunch.app" "$HOME/Applications/Nokcanlaunch.app" > install-when-quit.log 2>&1; then
    open "$HOME/Applications/Nokcanlaunch.app"
    break
  fi
  sleep 5
done
launchctl remove nokcanlaunch.installwait 2>/dev/null
