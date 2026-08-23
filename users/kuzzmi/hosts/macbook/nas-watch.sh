#!/bin/sh
# Reconciles the NAS "Media" share mount: direct SMB when 192.168.88.85 is
# reachable on the LAN, falling back to the localhost tunnel (see the
# nas-tunnel launchd agent) when it isn't. Sticky: only switches when the
# *currently mounted* source stops working, never just because a "better"
# path becomes available (avoids yanking an in-progress transfer).
#
# Managed declaratively via users/kuzzmi/hosts/macbook/default.nix — this
# file is placed at ~/.local/bin/nas-watch.sh by home-manager. Edit here,
# not on disk.
set -eu

REMOTE_HOST="192.168.88.85"
REMOTE_PORT=445
TUNNEL_HOST="127.0.0.1"
TUNNEL_PORT=1445
SHARE="Media"
SMB_USER="kuzzmi"
MOUNT_POINT="$HOME/mnt/nas/Media"
LOG="$HOME/Library/Logs/nas-watch.log"

log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" >>"$LOG"; }

reachable() {
  nc -z -w1 "$1" "$2" >/dev/null 2>&1
}

is_mounted() {
  mount | grep -q " on $MOUNT_POINT "
}

current_source_host() {
  # e.g. "//user@192.168.88.85/Media on /Users/x/mnt/nas/Media (smbfs, ...)"
  mount | grep " on $MOUNT_POINT " | sed -E 's#^//[^@]*@([^/]+)/.*#\1#'
}

mkdir -p "$MOUNT_POINT"

direct_up=0
reachable "$REMOTE_HOST" "$REMOTE_PORT" && direct_up=1

tunnel_up=0
reachable "$TUNNEL_HOST" "$TUNNEL_PORT" && tunnel_up=1

if is_mounted; then
  src="$(current_source_host)"
  case "$src" in
  "$REMOTE_HOST")
    [ "$direct_up" -eq 1 ] && exit 0
    ;;
  "$TUNNEL_HOST")
    [ "$tunnel_up" -eq 1 ] && exit 0
    ;;
  esac

  log "current mount ($src) unreachable, unmounting"
  if ! diskutil unmount "$MOUNT_POINT" >>"$LOG" 2>&1; then
    log "unmount failed (share busy?), will retry next run"
    exit 0
  fi
fi

# mount_smbfs -N (implicit Keychain lookup) is unreliable on current macOS
# even against a correct, port-matched entry, so we fetch the password
# ourselves via `security find-internet-password` and embed it in the URL.
# The password must be percent-encoded first — URL-reserved characters in
# it will otherwise break mount_smbfs's URL parser.
mount_share() {
  keychain_host="$1" # what the Keychain entry is stored under (-s)
  url_host="$2"       # host[:port] to actually put in the mount URL
  label="$3"          # for logging only

  password="$(security find-internet-password -a "$SMB_USER" -s "$keychain_host" -w 2>>"$LOG")" || password=""
  if [ -z "$password" ]; then
    log "no keychain password for $keychain_host, skipping $label mount"
    return 1
  fi
  encoded="$(jq -rn --arg s "$password" '$s|@uri')"
  password=""

  log "mounting $label ($url_host)"
  if mount_smbfs "//$SMB_USER:$encoded@$url_host/$SHARE" "$MOUNT_POINT" >>"$LOG" 2>&1; then
    encoded=""
  else
    encoded=""
    log "$label mount failed"
    return 1
  fi
}

if [ "$direct_up" -eq 1 ]; then
  mount_share "$REMOTE_HOST" "$REMOTE_HOST" "direct" || true
elif [ "$tunnel_up" -eq 1 ]; then
  mount_share "$TUNNEL_HOST" "$TUNNEL_HOST:$TUNNEL_PORT" "tunnel" || true
else
  log "neither direct nor tunnel reachable, skipping"
fi
