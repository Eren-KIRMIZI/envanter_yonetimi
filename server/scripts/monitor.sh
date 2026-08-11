#!/usr/bin/env bash
#
# Stokya saglik/uyari monitor scripti.
#
# /api/admin/monitoring ucu ile API/DB/cache sagligini yoklar, son backup'in
# tazeligini kontrol eder; sorun varsa log'a yazar ve cikis kodu 1 olur
# (cron/SystemdTimer alarm uretir). Bu script yalnizca sistem admin kredisi
# ile calisir (SYSTEM_ADMIN_EMAIL / SYSTEM_ADMIN_PASSWORD).
#
# Ortam degiskenleri:
#   SYSTEM_ADMIN_EMAIL      sistem admin email (login icin)
#   SYSTEM_ADMIN_PASSWORD   sistem admin sifre
#   API_BASE                API taban URL (varsayilan: http://localhost:3000/api)
#   BACKUP_DIR              backup dizini (tazelik kontrolu; varsayilan /var/backups/stokya)
#   MAX_BACKUP_AGE_HOURS    backup tazelik esigi saat (varsayilan: 26)
#   ERROR_5XX_THRESHOLD     son 5dk 5xx orani esigi %% (varsayilan: 1)
#
# Kron ornegi (5 dakikada bir):
#   */5 * * * * /opt/stokya/server/scripts/monitor.sh >> /var/log/stokya/monitor.log 2>&1

set -euo pipefail

EMAIL="${SYSTEM_ADMIN_EMAIL:-}"
PASS="${SYSTEM_ADMIN_PASSWORD:-}"
API="${API_BASE:-http://localhost:3000/api}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/stokya}"
MAX_AGE="${MAX_BACKUP_AGE_HOURS:-26}"
ERR5XX="${ERROR_5XX_THRESHOLD:-1}"

[ -n "$EMAIL" ] && [ -n "$PASS" ] || { echo "[$(date '+%F %T')] HATA: SYSTEM_ADMIN_EMAIL/PASSWORD tanimli degil" >&2; exit 2; }

log()  { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }
fail() { log "UYARI: $*"; exit 1; }

# 1) Login (sistem admin)
TOKEN="$(curl -fsS --max-time 10 -X POST "$API/auth/login" \
  -H 'Content-Type: application/json' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASS\"}" 2>/dev/null \
  | sed -n 's/.*"token":"\([^"]*\)".*/\1/p' || true)"
[ -n "$TOKEN" ] || fail "Sistem admin login basarisiz (kredi/sunucu hatali olabilir)"

# 2) Monitoring yokla
BODY="$(curl -fsS --max-time 15 "$API/admin/monitoring" -H "Authorization: Bearer $TOKEN" 2>/dev/null || true)"
[ -n "$BODY" ] || fail "Monitoring ucu yanit vermedi (sunucu ayakta mi?)"

# 3) Alanlari ayristir (sed ile hafif JSON parse)
apijson="$(printf '%s' "$BODY" | sed -n 's/.*"api":\([^}]*}\).*/\1/p' | sed 's/^[^{]*//;s/}.*/}/')"
dbhealthy="$(printf '%s' "$apijson" | sed -n 's/.*"healthy":\(true\|false\).*/\1/p')"
err5xx="$(printf '%s' "$apijson" | sed -n 's/.*"errorRate5xx":\([0-9.]*\).*/\1/p')"
dbjson="$(printf '%s' "$BODY" | sed -n 's/.*"db":\([^}]*}\).*/\1/p' | sed 's/^[^{]*//;s/}.*/}/')"
dbok="$(printf '%s' "$dbjson" | sed -n 's/.*"healthy":\(true\|false\).*/\1/p')"
cachejson="$(printf '%s' "$BODY" | sed -n 's/.*"cache":\([^}]*}\).*/\1/p' | sed 's/^[^{]*//;s/}.*/}/')"
cacheok="$(printf '%s' "$cachejson" | sed -n 's/.*"healthy":\(true\|false\).*/\1/p')"
cacheenabled="$(printf '%s' "$cachejson" | sed -n 's/.*"enabled":\(true\|false\).*/\1/p')"

# 4) Backup tazelik kontrolu
BACKUP_FRESH="true"
if [ -f "$BACKUP_DIR/latest" ]; then
  LAST="$(cat "$BACKUP_DIR/latest")"
  AGE_H="$(expr "$(date +%s)" - "$(date -d "${LAST:0:10} ${LAST:11}:${LAST:13}:00" +%s 2>/dev/null || date +%s)" 2>/dev/null || echo 9999)"
  AGE_H=$(( AGE_H / 3600 ))
  [ "$AGE_H" -le "$MAX_AGE" ] || BACKUP_FRESH="false"
else
  BACKUP_FRESH="false"
fi

FAIL=0
[ "$dbhealthy" = "true" ] || { log "UYARI: api.healthy != true (api=$apijson)"; FAIL=1; }
[ "$dbok" = "true" ]      || { log "UYARI: db.healthy != true (db=$dbjson)"; FAIL=1; }
if [ "$cacheenabled" = "true" ]; then
  [ "$cacheok" = "true" ] || { log "UYARI: cache.healthy != true (cache=$cachejson)"; FAIL=1; }
fi
if [ -n "$err5xx" ]; then
  ISBAD="$(awk -v a="$err5xx" -v t="$ERR5XX" 'BEGIN{print (a>t)?1:0}')"
  [ "$ISBAD" = "0" ] || { log "UYARI: 5xx orani %%$err5xx esigi asiyor"; FAIL=1; }
fi
[ "$BACKUP_FRESH" = "true" ] || { log "UYARI: son backup $MAX_AGE saatten eski (backup tazeligi kotu)"; FAIL=1; }

log "Durum: api.healthy=$dbhealthy db.healthy=$dbok cache(enabled=$cacheenabled,healthy=$cacheok) 5xx=%$err5xx backupFresh=$BACKUP_FRESH"

if [ "$FAIL" -eq 1 ]; then
  log "SORUN VAR: cikis kodu 1"
  exit 1
fi
log "Saglikli (exit 0)"
