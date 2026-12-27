#!/bin/sh
set -e

# `docker exec` runs as root. Switch to the user the schedule runs as, so a manual run that works proves
# the scheduled one can too.
RUN_AS="${BACKUP_USER:-backup}"
if [ "$(id -u)" = 0 ] && [ "$RUN_AS" != root ]; then
    exec gosu "$RUN_AS" "$0" "$@"
fi

BACKUP_MODE="${BACKUP_MODE:-tar}"

case "$BACKUP_MODE" in
    qdrant)   exec /usr/local/bin/qd-snapshot.sh ;;
    tar)      exec /usr/local/bin/tar-backup.sh ;;
    postgres) exec /usr/local/bin/pg-backup.sh ;;
    mariadb)  exec /usr/local/bin/mariadb-backup.sh ;;
    surreal)  exec /usr/local/bin/surreal-backup.sh ;;
    mongo)    exec /usr/local/bin/mongo-backup.sh ;;
    *)
        printf 'ERROR: Unknown BACKUP_MODE "%s". Valid: qdrant, tar, postgres, mariadb, surreal, mongo\n' "$BACKUP_MODE" >&2
        exit 1
        ;;
esac
