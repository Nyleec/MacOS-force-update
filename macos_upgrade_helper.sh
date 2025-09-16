#!/usr/bin/env bash
# macos_upgrade_helper.sh
# Helper to download Apple's full macOS installers and optionally create a bootable USB.
# This script DOES NOT bypass Apple's compatibility checks or modify system integrity.
# Use at your own risk. Always have a full backup before attempting upgrades.

set -euo pipefail

show_help() {
  cat <<EOF
Usage: $0 [options]

Options:
  --list           : List available installers that "softwareupdate --list-full-installer" can find
  --find-latest-intel : Suggest the latest macOS installer likely compatible with Intel Macs
  --download NAME  : Download the full installer for VERSION (e.g. 14.6) using "softwareupdate --fetch-full-installer"
  --make-usb PATH  : Create a bootable installer on the given USB device (e.g. /Volumes/INSTALLER)
  --help           : Show this help

Examples:
  $0 --list
  $0 --download 13.6
  $0 --download 13.6 --make-usb /Volumes/MyUSB

Note: This uses Apple's official `softwareupdate` and `createinstallmedia` tools where available.
EOF
}

if [[ ${#@} -eq 0 ]]; then
  show_help
  exit 0
fi

DOWNLOAD_VERSION=""
MAKE_USB=""
ACTION_LIST=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list) ACTION_LIST=1; shift ;;
    --find-latest-intel) ACTION_FIND_INTEL=1; shift ;;
    --download) DOWNLOAD_VERSION="$2"; shift 2 ;;
    --make-usb) MAKE_USB="$2"; shift 2 ;;
    --help) show_help; exit 0 ;;
    *) echo "Unknown arg: $1"; show_help; exit 1 ;;
  esac
done

if [[ $ACTION_LIST -eq 1 ]]; then
  echo "Looking for available full installers (this may take a moment)..."
  softwareupdate --list-full-installers || { echo "Failed to list installers. Are you on macOS with softwareupdate available?"; exit 1; }
  exit 0
fi

# Determine latest installer likely suitable for Intel Macs by parsing available installers.
find_latest_intel_installer() {
  # Use softwareupdate to list installers
  local list
  if ! list=$(softwareupdate --list-full-installers 2>/dev/null); then
    echo "Unable to query available installers." >&2
    return 1
  fi

  # Example lines look like: "   * macOS Ventura 13.6-22Gxxx (13.6)"
  # We'll extract version numbers and macOS names, then filter out ARM-only major releases.
  # Map of known ARM-only major versions: 14+ (Sonoma) may be Intel-compatible for some versions; but
  # rather than attempt to bypass compatibility, we'll pick the highest version whose installer string
  # mentions supported architectures or is historically Intel-capable (<=13.x). This is conservative.

  # Extract candidate versions
  local candidates
  candidates=$(echo "$list" | awk -F'(' '/\(/ {gsub(/\)/,"",$2); print $2}' | tr -d ' ')
  if [[ -z "$candidates" ]]; then
    echo "No installers found in softwareupdate output." >&2
    return 1
  fi

  # Prefer latest 13.x (Ventura) then 12.x (Monterey), etc. We'll pick the highest major <=13 found.
  local best=""
  for v in $candidates; do
    # v is like 13.6 or 12.7
    major=${v%%.*}
    if [[ $major -le 13 ]]; then
      if [[ -z "$best" || $(printf "%s\n%s\n" "$v" "$best" | sort -V | tail -n1) = "$v" ]]; then
        best=$v
      fi
    fi
  done

  if [[ -n "$best" ]]; then
    echo "$best"
    return 0
  fi

  # Fallback: return the numerically latest available
  echo $(echo "$candidates" | sort -V | tail -n1)
  return 0
}

if [[ ${ACTION_FIND_INTEL:-0} -eq 1 ]]; then
  echo "Determining latest installer likely compatible with Intel Macs..."
  find_latest_intel_installer || { echo "Could not determine a suitable Intel installer."; exit 1; }
  exit 0
fi

if [[ -n "$DOWNLOAD_VERSION" ]]; then
  echo "Downloading macOS ${DOWNLOAD_VERSION} full installer from Apple..."
  sudo softwareupdate --fetch-full-installer --full-installer-version ${DOWNLOAD_VERSION} || { echo "Download failed or installer not available for this machine."; exit 1; }
  echo "Download finished. The installer should be in /Applications as 'Install macOS *.app' if successful."

  if [[ -n "$MAKE_USB" ]]; then
    if [[ ! -d "$MAKE_USB" ]]; then
      echo "Target USB path '$MAKE_USB' not found. Please mount the USB and supply the mount point (e.g. /Volumes/InstallUSB).";
      exit 1;
    fi
    # find the installer app
    INSTALLER_APP=$(ls -d /Applications/Install\ macOS*app 2>/dev/null | head -n1 || true)
    if [[ -z "$INSTALLER_APP" ]]; then
      echo "Installer app not found in /Applications. Aborting USB creation."; exit 1;
    fi
    echo "Creating bootable installer on $MAKE_USB (this will erase the target)."
    sudo "$INSTALLER_APP/Contents/Resources/createinstallmedia" --volume "$MAKE_USB" --nointeraction || { echo "createinstallmedia failed."; exit 1; }
    echo "Bootable installer created on $MAKE_USB"
  fi
fi

exit 0
