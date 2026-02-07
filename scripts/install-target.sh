#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat << 'USAGE'
install-target.sh - install clip-receiver on the target machine

Usage:
  ./scripts/install-target.sh --display :1

Options:
  --display VALUE   X11 DISPLAY to use on the target (e.g. :1)
  --install-dir DIR Install directory for binaries (default: ~/.local/bin)
  --config-file PATH Config file path (default: ~/.config/clip-sync/target.env)
  --no-xhost        Skip running xhost to allow local user access
  --force           Overwrite existing files
  --help            Show this help
USAGE
}

DISPLAY_VALUE=""
INSTALL_DIR="$HOME/.local/bin"
CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/clip-sync/target.env"
RUN_XHOST="yes"
FORCE="no"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --display)
      DISPLAY_VALUE="$2"
      shift 2
      ;;
    --install-dir)
      INSTALL_DIR="$2"
      shift 2
      ;;
    --config-file)
      CONFIG_FILE="$2"
      shift 2
      ;;
    --no-xhost)
      RUN_XHOST="no"
      shift
      ;;
    --force)
      FORCE="yes"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
 done

if [ -z "$DISPLAY_VALUE" ]; then
  DISPLAY_VALUE="${DISPLAY:-}"
fi

if [ -z "$DISPLAY_VALUE" ]; then
  echo "install-target: DISPLAY not set. Use --display :N (e.g. :1)." >&2
  exit 1
fi

if ! command -v xclip >/dev/null 2>&1; then
  echo "install-target: xclip not found. Install it with: sudo apt install xclip" >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR"
mkdir -p "$(dirname "$CONFIG_FILE")"

TARGET_BIN="$INSTALL_DIR/clip-receiver"
if [ -e "$TARGET_BIN" ] && [ "$FORCE" != "yes" ]; then
  echo "install-target: $TARGET_BIN already exists. Use --force to overwrite." >&2
  exit 1
fi

cp "$(dirname "$0")/../bin/clip-receiver" "$TARGET_BIN"
chmod +x "$TARGET_BIN"

if [ -e "$CONFIG_FILE" ] && [ "$FORCE" != "yes" ]; then
  echo "install-target: $CONFIG_FILE already exists. Use --force to overwrite." >&2
else
  cat << CONFIG > "$CONFIG_FILE"
# Target clipboard receiver config
CLIP_DISPLAY="$DISPLAY_VALUE"
CONFIG
fi

if [ "$RUN_XHOST" = "yes" ]; then
  if command -v xhost >/dev/null 2>&1; then
    DISPLAY="$DISPLAY_VALUE" xhost +SI:localuser:"$USER" >/dev/null 2>&1 || true
  else
    echo "install-target: xhost not found. You may need: sudo apt install x11-xserver-utils" >&2
  fi
fi

cat << 'DONE'
Target install complete.

Notes:
- Ensure your X11 session uses the same DISPLAY you configured.
- If clipboard writes fail with permissions, run:
  xhost +SI:localuser:$USER
DONE
