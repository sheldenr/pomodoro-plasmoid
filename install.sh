#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="${SCRIPT_DIR}/package"
ARCHIVE_PATH="${SCRIPT_DIR}/pomodoro-tracker.plasmoid"
PLASMOID_ID="dev.pomodoro.tracker"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Error: kpackagetool6 not found. Please install KDE Plasma 6 tools." >&2
    exit 1
fi

if command -v zip >/dev/null 2>&1; then
    rm -f "${ARCHIVE_PATH}"
    (cd "${PKG_DIR}" && zip -rq "${ARCHIVE_PATH}" metadata.json contents)
fi

if kpackagetool6 --type Plasma/Applet --show "${PLASMOID_ID}" >/dev/null 2>&1; then
    echo "Upgrading ${PLASMOID_ID}..."
    kpackagetool6 --type Plasma/Applet --upgrade "${PKG_DIR}"
else
    echo "Installing ${PLASMOID_ID}..."
    kpackagetool6 --type Plasma/Applet --install "${PKG_DIR}"
fi

echo "Done! Add 'Pomodoro Tracker' to your panel via Edit Mode -> Add Widgets."
