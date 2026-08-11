#!/usr/bin/env bash
#
# Stokya backup dogrulama / restore scripti.
#
# Kullanim:
#   restore.sh <dump.dump> [uploads.tar.gz]
#
# Dump'i gecici (scratch) bir DB'ye geri yukler, sanity sorgulari calistirir
# ve "restore gercekten mumkun mu" sorusunu kanitlar. Varsayilan olarak yalniz
# dogrular; gercek geri yukleme icin --apply verilir.
#
#   restore.sh backup.dump                       -> dogrula (DB'ye dokunmaz)
#   restore.sh backup.dump --apply               -> mevcut DB'yi degistirir
#   restore.sh backup.dump uploads.tar.gz --apply
#
# UYARI: --apply mevcut PGDATABASE'ini EZER. Once yedek alinmis oldugundan emin olun.
#
# Ortam degiskenleri:
#   PGHOST/PGPORT/PGUSER/PGPASSWORD   baglanti (DB olusturma yetkisi gerekir)
#   PGDATABASE                        hedef DB (varsayilan: stokya)
#   SCRATCH_DB                        dogrulama DB adi (varsayilan: stokya_verify)

set -euo pipefail

DUMP="${1:-}"
APPLY=0
UP_TAR=""
for a in "${@:2}"; do
  case "$a" in
    --apply) APPLY=1 ;;
    *.tar.gz) UP_TAR="$a" ;;
    *) echo "Bilinmeyen arguman: $a" >&2; exit 2 ;;
  esac
done

[ -n "$DUMP" ] || { echo "Kullanim: restore.sh <dump.dump> [uploads.tar.gz] [--apply]" >&2; exit 2; }
[ -f "$DUMP" ] || { echo "Dump dosyasi yok: $DUMP" >&2; exit 2; }

PGHOST="${PGHOST:-localhost}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:-postgres}"
SCRATCH_DB="${SCRATCH_DB:-stokya_verify}"
TARGET_DB="${PGDATABASE:-stokya}"
export PGPASSWORD="${PGPASSWORD:-}"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }
fail() { log "HATA: $*"; exit 1; }
psql_run() { psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$1" -v ON_ERROR_STOP=1 -qtAc "$2"; }

# 1) Dump yapisini dogrula
log "Dump dogrulaniyor: $DUMP"
pg_restore --list "$DUMP" >/dev/null 2>/dev/null || fail "Dump okunamadi (bozuk/eksik): $DUMP"

if [ "$APPLY" -eq 1 ]; then
  log "==> --apply verildi, $TARGET_DB uzerine geri yukleniyor (mevcut veri EZILECEK) =="
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -c "DROP DATABASE IF EXISTS \"$TARGET_DB\";"
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -c "CREATE DATABASE \"$TARGET_DB\";"
  pg_restore --no-owner --no-acl -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$TARGET_DB" "$DUMP" \
    || fail "pg_restore basarisiz: $TARGET_DB"
  log "Restore tamam: $TARGET_DB"
  if [ -n "$UP_TAR" ]; then
    log "Uploads geri yukleniyor: $UP_TAR"
    STOKYA_DIR="${STOKYA_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
    tar -xzf "$UP_TAR" -C "$STOKYA_DIR" || fail "Uploads geri yukleme basarisiz"
    log "Uploads restore tamam: $STOKYA_DIR/uploads"
  fi
  VERIFY_DB="$TARGET_DB"
else
  # Dogrulama: gecici DB'ye yukle, kontrol et, sil.
  log "Dogrulama DB'si olusturuluyor: $SCRATCH_DB"
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -c "DROP DATABASE IF EXISTS \"$SCRATCH_DB\";"
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -c "CREATE DATABASE \"$SCRATCH_DB\";"
  if ! pg_restore --no-owner --no-acl -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$SCRATCH_DB" "$DUMP" >/dev/null 2>/tmp/stokya_verify.err; then
    psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -c "DROP DATABASE IF EXISTS \"$SCRATCH_DB\";" >/dev/null 2>&1
    fail "Scratch restore basarisiz: $(tail -n 3 /tmp/stokya_verify.err)"
  fi
  VERIFY_DB="$SCRATCH_DB"
fi

# 2) Sanity sorgulari
sanity() {
  local label="$1" sql="$2"
  local val
  val="$(psql_run "$VERIFY_DB" "$sql" 2>/dev/null || echo 'HATA')"
  if [ "$val" = "HATA" ] || [ -z "$val" ]; then
    log "SANITY HATA: $label"
    return 1
  fi
  log "  $label: $val"
}

FAILED=0
sanity "users   (toplam)"        "SELECT COUNT(*) FROM users;"          || FAILED=1
sanity "products(toplam)"        "SELECT COUNT(*) FROM products;"       || FAILED=1
sanity "sales   (toplam)"        "SELECT COUNT(*) FROM sales;"          || FAILED=1
sanity "credits (toplam)"        "SELECT COUNT(*) FROM credits;"        || FAILED=1
sanity "migration sayisi"        "SELECT COUNT(*) FROM schema_migrations;" || FAILED=1
sanity "users   (aktif)"         "SELECT COUNT(*) FROM users WHERE is_active = true;" || FAILED=1
sanity "urun stok toplami"       "SELECT COALESCE(SUM(stock),0)::int FROM products;" || FAILED=1
sanity "satis tutari toplami"    "SELECT COALESCE(SUM(total_price),0)::float FROM sales;" || FAILED=1
sanity "veresiye kalan borc"     "SELECT COALESCE(SUM(remaining_amount),0)::float FROM credits;" || FAILED=1

if [ "$FAILED" -eq 1 ]; then
  if [ "$APPLY" -ne 1 ]; then
    psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -c "DROP DATABASE IF EXISTS \"$SCRATCH_DB\";" >/dev/null 2>&1
  fi
  fail "Restore dogrulamasi BASARISIZ"
fi

if [ "$APPLY" -eq 1 ]; then
  log "Restore + dogrulama tamam (exit 0)."
else
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -c "DROP DATABASE IF EXISTS \"$SCRATCH_DB\";" >/dev/null 2>&1
  log "Restore dogrulamasi tamam: backup gecerli (exit 0)."
fi
