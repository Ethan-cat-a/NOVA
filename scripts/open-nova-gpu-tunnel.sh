#!/bin/sh
set -eu

NOVA_AUTODL_SSH_HOST="${NOVA_AUTODL_SSH_HOST:-connect.cqa1.seetacloud.com}"
NOVA_AUTODL_SSH_PORT="${NOVA_AUTODL_SSH_PORT:-38598}"

case "$NOVA_AUTODL_SSH_PORT" in
  ''|*[!0-9]*)
    printf 'The SSH port must be numeric.\n' >&2
    exit 2
    ;;
esac

exec ssh -CNg \
  -o ExitOnForwardFailure=yes \
  -o ServerAliveInterval=30 \
  -o ServerAliveCountMax=3 \
  -p "$NOVA_AUTODL_SSH_PORT" \
  -L 6006:127.0.0.1:6006 \
  "root@$NOVA_AUTODL_SSH_HOST"
