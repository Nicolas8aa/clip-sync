#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

usage() {
  cat << 'USAGE'
install.sh - wrapper for host/target install

Usage:
  ./scripts/install.sh host [options]
  ./scripts/install.sh target [options]

Run the subcommand with --help to see options.
USAGE
}

if [ "$#" -lt 1 ]; then
  usage
  exit 1
fi

case "$1" in
  host)
    shift
    exec "$ROOT_DIR/scripts/install-host.sh" "$@"
    ;;
  target)
    shift
    exec "$ROOT_DIR/scripts/install-target.sh" "$@"
    ;;
  -h|--help|help)
    usage
    exit 0
    ;;
  *)
    echo "Unknown subcommand: $1" >&2
    usage
    exit 1
    ;;
esac
