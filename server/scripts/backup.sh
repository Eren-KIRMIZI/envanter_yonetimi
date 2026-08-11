#!/usr/bin/env bash
#
# Stokya PostgreSQL + uploads backup scripti.
#
# Yerel disk'e alir, dump'i dogrular, retention uygular ve log'a yazar.
# Basarisizlikta cikis kodu 1'dir (cron tarafindan yakalanir / alarm uretir).
#
# Ortam degiskenleri (varsayilanlar):
#   PGHOST/PGPORT/PGUSER/PGPASSWORD/PGDATABASE   pg_dump baglanti bilgisi
#   STOKYA_DIR        server kok dizini (varsayilan: scriptin bir ustu)
#   UPLOADS_DIR       uploads dizini (varsayilan: $STOKYA_DIR/uploads)
#   BACKUP_DIR        backup hedefi (varsayilan: /var/backups/stokya)
#   BACKUP_RETENTION_DAYS   gunluk backup saklama (varsayilan: 14)
#
# Kron ornegi (gunluk 02:30):
#   30 2 * * * /opt/stokya/server/scripts/backup.sh >> /var/log/stokya/backup.log 2>&1

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STOKYA_DIR="${STOKYA_DIR:-$(dirname "$SCRIPT_DIR")}"
UPLOADS_DIR="${UPLOADS_DIR:-$STOKYA_DIR/uploads}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/stokya}"
RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-14}"
STAMP="$(date +%Y-%m-%d_%H%M)"

mkdir -p "$BACKUP_DIR/daily" "$BACKUP_DIR/uploads"

log()  { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }
fail() { log "HATA: $*"; exit 1; }

log "Backup basliyor (stamp: $STAMP)"

# 1) PostgreSQL dump (custom format, sikistirmali)
DUMP="$BACKUP_DIR/daily/stokya_$STAMP.dump"
if ! PGPASSWORD="${PGPASSWORD:-}" pg_dump \
  --format=custom \
  --no-owner \
  --no-acl \
  --host="${PGHOST:-localhost}" \
  --port="${PGPORT:-5432}" \
  --username="${PGUSER:-postgres}" \
  --dbname="${PGDATABASE:-stokya}" \
  --file="$DUMP" 2>/tmp/stokya_pg_dump.err; then
  fail "pg_dump basarisiz: $(tail -n 3 /tmp/stokya_pg_dump.err)"
fi

# 2) Dump dogrulamasi (dosya bozuk/eksikse `pg_restore --list` burada patlar)
if ! pg_restore --list "$DUMP" >/dev/null 2>/tmp/stokya_pg_restore.err; then
  rm -f "$DUMP"
  fail "pg_dump dogrulamasi basarisiz: $(tail -n 3 /tmp/stokya_pg_restore.err)"
fi
log "pg_dump dogrulandi: $(du -h "$DUMP" | cut -f1) ($DUMP)"

# 3) Uploads arsivi
UP_TAR="$BACKUP_DIR/uploads/uploads_$STAMP.tar.gz"
if [ -d "$UPLOADS_DIR" ] && [ -n "$(ls -A "$UPLOADS_DIR" 2>/dev/null)" ]; then
  if ! tar -czf "$UP_TAR" -C "$(dirname "$UPLOADS_DIR")" "$(basename "$UPLOADS_DIR")" 2>/tmp/stokya_tar.err; then
    fail "uploads tar basarisiz: $(tail -n 3 /tmp/stokya_tar.err)"
  fi
  gzip -t "$UP_TAR" || { rm -f "$UP_TAR"; fail "uploads arsivi bozuk: $UP_TAR"; }
  log "Uploads arsivlendi: $(du -h "$UP_TAR" | cut -f1)"
else
  UP_TAR=""
  log "Uploads dizini bos, arsiv alinmadi."
fi

# 4) Son backup marker'i (monitor.sh tazelik kontrolu icin)
echo "$STAMP" > "$BACKUP_DIR/latest"

# 5) Retention: gunluk backup'lari ilk N gunden sonra sil
find "$BACKUP_DIR/daily" -type f -name 'stokya_*.dump' -mtime +"$RETENTION_DAYS" -delete 2>/dev/null
find "$BACKUP_DIR/uploads" -type f -name 'uploads_*.tar.gz' -mtime +"$RETENTION_DAYS" -delete 2>/dev/null

log "Backup tamam (exit 0). Retention: son $RETENTION_DAYS gun."
