#!/usr/bin/env bash
# ==============================================================================
# PowerStation Automated Encrypted Database Backup (AES-256-CBC + PBKDF2)
# - Runs full SQL Server backup inside container
# - Compresses (gzip), encrypts (OpenSSL AES-256-CBC, 600k PBKDF2 iterations)
# - Writes SHA-256 checksum, enforces daily + weekly retention, optional rclone
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${DEPLOY_DIR}/.env"

if [[ -f "${ENV_FILE}" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
  set +a
fi

: "${MSSQL_SA_PASSWORD:?MSSQL_SA_PASSWORD must be set in deploy/.env}"
: "${BACKUP_ENCRYPTION_PASSPHRASE:?BACKUP_ENCRYPTION_PASSPHRASE must be set in deploy/.env}"

SQL_CONTAINER="${SQL_CONTAINER:-powerstation-sqlserver}"
DB_NAME="${DB_NAME:-PowerStationDb}"
BACKUP_ROOT="${BACKUP_ROOT:-/var/backups/powerstation}"
DAILY_DIR="${BACKUP_ROOT}/daily"
WEEKLY_DIR="${BACKUP_ROOT}/weekly"
RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-14}"
WEEKLY_KEEP="${BACKUP_WEEKLY_KEEP:-4}"
RCLONE_REMOTE="${RCLONE_REMOTE:-}"

TIMESTAMP="$(date -u +%Y-%m-%d_%H%M%S)"
DAY_OF_WEEK="$(date -u +%u)" # 7 = Sunday
BASE_NAME="powerstation_${TIMESTAMP}"
CONTAINER_BAK="/var/opt/mssql/backup/${BASE_NAME}.bak"
TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "${TMP_DIR}"
  docker exec "${SQL_CONTAINER}" rm -f "${CONTAINER_BAK}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

mkdir -p "${DAILY_DIR}" "${WEEKLY_DIR}"

echo "[$(date -u +%FT%TZ)] Starting SQL Server backup for ${DB_NAME}..."
docker exec "${SQL_CONTAINER}" /bin/bash -c "
  SQLCMD='/opt/mssql-tools18/bin/sqlcmd'
  FLAGS='-C'
  if [ ! -x \"\$SQLCMD\" ]; then
    SQLCMD='/opt/mssql-tools/bin/sqlcmd'
    FLAGS=''
  fi
  \"\$SQLCMD\" -S localhost -U sa -P \"${MSSQL_SA_PASSWORD}\" \$FLAGS -b -Q \"BACKUP DATABASE [${DB_NAME}] TO DISK = N'${CONTAINER_BAK}' WITH FORMAT, INIT, CHECKSUM, STATS = 25;\"
"

docker cp "${SQL_CONTAINER}:${CONTAINER_BAK}" "${TMP_DIR}/${BASE_NAME}.bak"

echo "[$(date -u +%FT%TZ)] Compressing and encrypting backup with AES-256-CBC (PBKDF2 600k)..."
gzip -9 -c "${TMP_DIR}/${BASE_NAME}.bak" > "${TMP_DIR}/${BASE_NAME}.sql.gz"

FINAL_ARCHIVE="${DAILY_DIR}/${BASE_NAME}.sql.gz.enc"
openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -salt \
  -in "${TMP_DIR}/${BASE_NAME}.sql.gz" \
  -out "${FINAL_ARCHIVE}" \
  -pass env:BACKUP_ENCRYPTION_PASSPHRASE

sha256sum "${FINAL_ARCHIVE}" > "${FINAL_ARCHIVE}.sha256"
chmod 600 "${FINAL_ARCHIVE}" "${FINAL_ARCHIVE}.sha256"

# Preserve weekly snapshot every Sunday
if [[ "${DAY_OF_WEEK}" == "7" ]]; then
  cp "${FINAL_ARCHIVE}" "${WEEKLY_DIR}/"
  cp "${FINAL_ARCHIVE}.sha256" "${WEEKLY_DIR}/"
fi

# Retention enforcement (daily & weekly)
find "${DAILY_DIR}" -type f \( -name '*.sql.gz.enc' -o -name '*.sha256' \) -mtime +"${RETENTION_DAYS}" -delete
ls -1t "${WEEKLY_DIR}"/*.sql.gz.enc 2>/dev/null | tail -n +"$((WEEKLY_KEEP + 1))" | while read -r old_weekly; do
  rm -f "${old_weekly}" "${old_weekly}.sha256"
done

# Optional off-site encrypted upload via rclone
if [[ -n "${RCLONE_REMOTE}" ]]; then
  echo "[$(date -u +%FT%TZ)] Uploading encrypted archive to ${RCLONE_REMOTE}..."
  rclone copy "${FINAL_ARCHIVE}" "${RCLONE_REMOTE}/daily/"
  rclone copy "${FINAL_ARCHIVE}.sha256" "${RCLONE_REMOTE}/daily/"
  if [[ "${DAY_OF_WEEK}" == "7" ]]; then
    rclone copy "${FINAL_ARCHIVE}" "${RCLONE_REMOTE}/weekly/"
    rclone copy "${FINAL_ARCHIVE}.sha256" "${RCLONE_REMOTE}/weekly/"
  fi
fi

echo "[$(date -u +%FT%TZ)] Backup completed successfully: ${FINAL_ARCHIVE}"
