#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat << 'USAGE'
install-host.sh - install clip-sync on the host machine

Usage:
  ./scripts/install-host.sh --target user@target

Options:
  --target VALUE    SSH target in user@host form (required)
  --identity PATH   SSH private key path (default: ~/.ssh/id_ed25519_clipai)
  --interval SECS   Poll interval (default: 0.5)
  --remote-cmd CMD  Remote command (default: '$HOME/.local/bin/clip-receiver')
  --gen-key         Generate the SSH key if it doesn't exist
  --copy-id         Run ssh-copy-id with the identity to the target
  --install-dir DIR Install directory for binaries (default: ~/.local/bin)
  --config-file PATH Config file path (default: ~/.config/clip-sync/host.env)
  --install-service Install and enable systemd --user service (optional)
  --reinstall       Overwrite files (keeps service optional)
  --force           Overwrite existing files
  --help            Show this help
USAGE
}

TARGET=""
IDENTITY="$HOME/.ssh/id_ed25519_clipai"
INTERVAL="0.5"
REMOTE_CMD='$HOME/.local/bin/clip-receiver'
INSTALL_DIR="$HOME/.local/bin"
CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/clip-sync/host.env"
HOST_DISPLAY="${DISPLAY:-}"
HOST_XAUTHORITY="${XAUTHORITY:-}"
GEN_KEY="no"
COPY_ID="no"
INSTALL_SERVICE="no"
FORCE="no"
REINSTALL="no"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --target)
      TARGET="$2"
      shift 2
      ;;
    --identity)
      IDENTITY="$2"
      shift 2
      ;;
    --interval)
      INTERVAL="$2"
      shift 2
      ;;
    --remote-cmd)
      REMOTE_CMD="$2"
      shift 2
      ;;
    --gen-key)
      GEN_KEY="yes"
      shift
      ;;
    --copy-id)
      COPY_ID="yes"
      shift
      ;;
    --install-dir)
      INSTALL_DIR="$2"
      shift 2
      ;;
    --config-file)
      CONFIG_FILE="$2"
      shift 2
      ;;
    --install-service)
      INSTALL_SERVICE="yes"
      shift
      ;;
    --reinstall)
      REINSTALL="yes"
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

if [ "$REINSTALL" = "yes" ]; then
  FORCE="yes"
fi

if [ -z "$TARGET" ]; then
  echo "install-host: --target is required." >&2
  usage
  exit 1
fi
REMOTE_CMD="${REMOTE_CMD%\"}"
REMOTE_CMD="${REMOTE_CMD#\"}"
REMOTE_CMD="${REMOTE_CMD%\'}"
REMOTE_CMD="${REMOTE_CMD#\'}"

if ! command -v xclip >/dev/null 2>&1; then
  echo "install-host: xclip not found. Install it with: sudo apt install xclip" >&2
  exit 1
fi

if ! command -v ssh >/dev/null 2>&1; then
  echo "install-host: ssh not found. Install openssh-client." >&2
  exit 1
fi

if [ "$GEN_KEY" = "yes" ] && [ ! -f "$IDENTITY" ]; then
  mkdir -p "$(dirname "$IDENTITY")"
  ssh-keygen -t ed25519 -f "$IDENTITY" -N ""
fi

if [ ! -f "$IDENTITY" ]; then
  echo "install-host: identity key not found at $IDENTITY" >&2
  echo "install-host: set --identity to an existing key or use --gen-key" >&2
  IDENTITY=""
fi

if [ "$COPY_ID" = "yes" ]; then
  if [ -z "$IDENTITY" ]; then
    echo "install-host: cannot run ssh-copy-id without a valid identity" >&2
    exit 1
  fi
  if ! command -v ssh-copy-id >/dev/null 2>&1; then
    echo "install-host: ssh-copy-id not found. Install openssh-client." >&2
    exit 1
  fi
  ssh-copy-id -i "$IDENTITY" "$TARGET"
fi

mkdir -p "$INSTALL_DIR"
mkdir -p "$(dirname "$CONFIG_FILE")"

HOST_BIN="$INSTALL_DIR/clip-sync"
if [ -e "$HOST_BIN" ] && [ "$FORCE" != "yes" ]; then
  echo "install-host: $HOST_BIN already exists. Use --force to overwrite." >&2
  exit 1
fi

cp "$(dirname "$0")/../bin/clip-sync" "$HOST_BIN"
chmod +x "$HOST_BIN"

if [ -e "$CONFIG_FILE" ] && [ "$FORCE" != "yes" ]; then
  echo "install-host: $CONFIG_FILE already exists. Use --force to overwrite." >&2
else
  escape_squote() {
    printf "%s" "$1" | sed "s/'/'\"'\"'/g"
  }
  REMOTE_CMD_ESCAPED="$(escape_squote "$REMOTE_CMD")"
  cat << CONFIG > "$CONFIG_FILE"
# Host clipboard sync config
CLIP_TARGET="$TARGET"
CLIP_IDENTITY="$IDENTITY"
CLIP_INTERVAL="$INTERVAL"
CLIP_REMOTE_CMD='$REMOTE_CMD_ESCAPED'
CLIP_HOST_DISPLAY="$HOST_DISPLAY"
CLIP_XAUTHORITY="$HOST_XAUTHORITY"
CONFIG
fi

if [ "$INSTALL_SERVICE" = "yes" ]; then
  SYSTEMD_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
  mkdir -p "$SYSTEMD_DIR"
  SERVICE_PATH="$SYSTEMD_DIR/clip-sync.service"

  if [ -e "$SERVICE_PATH" ] && [ "$FORCE" != "yes" ]; then
    echo "install-host: $SERVICE_PATH already exists. Use --force to overwrite." >&2
    exit 1
  fi

  cp "$(dirname "$0")/../systemd/clip-sync.service" "$SERVICE_PATH"

  systemctl --user daemon-reload
  systemctl --user reset-failed clip-sync.service >/dev/null 2>&1 || true
  systemctl --user enable --now clip-sync.service
fi

cat << 'DONE'
Host install complete.

To run once now:
  ~/.local/bin/clip-sync run

To send current clipboard once:
  ~/.local/bin/clip-sync send-once
DONE
