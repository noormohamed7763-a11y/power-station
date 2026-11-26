#!/usr/bin/env bash
# ==============================================================================
# PowerStation Verified Encrypted Database Restore Script
# Usage: ./restore_db.sh /var/backups/powerstation/daily/powerstation_YYYY-MM-DD_HHMMSS.sql.gz.enc
# ==============================================================================

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <path-to-encrypted-backup.sql.gz.enc>" >&2
  exit 1
fi

ARCHIVE_PATH="$1"
CHECKSUM_PATH="${ARCHIVE_PATH}.sha256"

if [[ ! -f "${ARCHIVE_PATH}" ]]; then
  echo "ERROR: Backup archive not found: ${ARCHIVE_PATH}" >&2
  exit 1
fi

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
TMP_DIR="$(mktemp -d)"
RESTORE_BAK="/var/opt/mssql/backup/restore_$(date -u +%s).bak"

cleanup() {
  rm -rf "${TMP_DIR}"
  docker exec "${SQL_CONTAINER}" rm -f "${RESTORE_BAK}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

if [[ -f "${CHECKSUM_PATH}" ]]; then
  echo "[1/4] Verifying SHA-256 checksum..."
  (cd "$(dirname "${ARCHIVE_PATH}")" && sha256sum -c "$(basename "${CHECKSUM_PATH}")")
else
  echo "WARNING: Checksum file ${CHECKSUM_PATH} not found — skipping checksum check."
fi

echo "[2/4] Decrypting archive with AES-256-CBC (PBKDF2 600k)..."
openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 \
  -in "${ARCHIVE_PATH}" \
  -out "${TMP_DIR}/restore.sql.gz" \
  -pass env:BACKUP_ENCRYPTION_PASSPHRASE

echo "[3/4] Decompressing backup..."
gunzip -c "${TMP_DIR}/restore.sql.gz" > "${TMP_DIR}/restore.bak"

echo "[4/4] Restoring ${DB_NAME} into ${SQL_CONTAINER} (WITH REPLACE)..."
docker cp "${TMP_DIR}/restore.bak" "${SQL_CONTAINER}:${RESTORE_BAK}"

docker exec "${SQL_CONTAINER}" /bin/bash -c "
  SQLCMD='/opt/mssql-tools18/bin/sqlcmd'
  FLAGS='-C'
  if [ ! -x \"\$SQLCMD\" ]; then
    SQLCMD='/opt/mssql-tools/bin/sqlcmd'
    FLAGS=''
  fi
  \"\$SQLCMD\" -S localhost -U sa -P \"${MSSQL_SA_PASSWORD}\" \$FLAGS -b -Q \"
    IF DB_ID(N'${DB_NAME}') IS NOT NULL
    BEGIN
      ALTER DATABASE [${DB_NAME}] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    END
    RESTORE DATABASE [${DB_NAME}] FROM DISK = N'${RESTORE_BAK}' WITH REPLACE, STATS = 25;
    ALTER DATABASE [${DB_NAME}] SET MULTI_USER;
  \"
"

echo "Restore completed successfully for database [${DB_NAME}]."
