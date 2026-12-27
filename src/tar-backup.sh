#!/bin/sh
set -e
# Generic volume backup — tars a mounted volume and writes to the daily archive,
# then applies tiered retention.

SOURCE="${BACKUP_SOURCE:-/data}"
ARCHIVE="${BACKUP_ARCHIVE:-/archive}"
PREFIX="${BACKUP_PREFIX:-backup}"

[ -d "$SOURCE" ] || { printf 'ERROR: BACKUP_SOURCE "%s" is not a directory\n' "$SOURCE" >&2; exit 1; }

DEST="${ARCHIVE}/daily/${PREFIX}_$(date +%Y%m%d).tar.gz"

# Written under a hidden name and renamed only on success, so a failed run never leaves a file that looks
# like a backup, and never replaces an earlier good one from the same day.
TMP="${ARCHIVE}/daily/.${PREFIX}.partial"
trap 'rm -f "$TMP"' EXIT
mkdir -p "${ARCHIVE}/daily"
rm -f "$TMP"
echo "Backing up ${SOURCE} to ${DEST}..."
# GNU tar: 1 = a file changed while it was read (normal on a live volume), 2 = something could not be read.
rc=0
tar -czf "$TMP" -C "${SOURCE}" . || rc=$?
if [ "$rc" -gt 1 ]; then
    printf 'ERROR: %s was not fully read as user %s (uid %s), so no backup was written. If its files are private to another user, set BACKUP_USER=root\n' \
        "$SOURCE" "$(id -un)" "$(id -u)" >&2
    exit "$rc"
fi
[ "$rc" -eq 0 ] || echo "WARNING: some files changed while they were being read; the backup was kept"
mv "$TMP" "$DEST"

/usr/local/bin/retention.sh "$DEST"
