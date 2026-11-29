#!/usr/bin/env bash
set -euo pipefail

: "${SERVICE_NAME:?SERVICE_NAME is required}"
: "${ENVIRONMENT_NAME:?ENVIRONMENT_NAME is required}"
: "${IMAGE_REPOSITORY:?IMAGE_REPOSITORY is required}"
: "${IMAGE_DIGEST:?IMAGE_DIGEST is required}"

APP_NAME="ca-mr-${SERVICE_NAME}-${ENVIRONMENT_NAME}-01"
RG_NAME="rg-mr-${SERVICE_NAME}-${ENVIRONMENT_NAME}-eus2-01"
APPI_NAME="appi-mr-${SERVICE_NAME}-${ENVIRONMENT_NAME}-01"
NEW_REV_SUFFIX="rev-${IMAGE_DIGEST:7:8}"

az containerapp update   --name "${APP_NAME}"   --resource-group "${RG_NAME}"   --image "acrmrprodshared01.azurecr.io/${IMAGE_REPOSITORY}@${IMAGE_DIGEST}"   --revision-suffix "${NEW_REV_SUFFIX}"

az containerapp revision label add   --name "${APP_NAME}"   --resource-group "${RG_NAME}"   --revision "${APP_NAME}--${NEW_REV_SUFFIX}"   --label canary

for WEIGHT in 10 30 60; do
  STABLE_WEIGHT=$((100 - WEIGHT))
  az containerapp ingress traffic set     --name "${APP_NAME}"     --resource-group "${RG_NAME}"     --label-weight stable="${STABLE_WEIGHT}" canary="${WEIGHT}"

  sleep 180

  ERROR_RATE=$(az monitor app-insights query     --app "${APPI_NAME}"     --resource-group "${RG_NAME}"     --analytics-query "requests | where timestamp > ago(3m) and cloud_RoleInstance contains '${NEW_REV_SUFFIX}' | summarize errRate = round(100.0 * countif(toint(resultCode) >= 500) / count(), 2) | project errRate"     --query "tables[0].rows[0][0]" -o tsv || echo "0")

  P99_MS=$(az monitor app-insights query     --app "${APPI_NAME}"     --resource-group "${RG_NAME}"     --analytics-query "requests | where timestamp > ago(3m) and cloud_RoleInstance contains '${NEW_REV_SUFFIX}' | summarize p99 = percentile(duration, 99) | project p99"     --query "tables[0].rows[0][0]" -o tsv || echo "0")

  if awk "BEGIN {exit !(${ERROR_RATE:-0} > 0.5 || ${P99_MS:-0} > 250)}"; then
    echo "[ROLLBACK] SLO threshold breached (5xx=${ERROR_RATE}%, p99=${P99_MS}ms). Reverting to stable=100%."
    az containerapp ingress traffic set       --name "${APP_NAME}"       --resource-group "${RG_NAME}"       --label-weight stable=100 canary=0
    az containerapp revision deactivate       --name "${APP_NAME}"       --resource-group "${RG_NAME}"       --revision "${APP_NAME}--${NEW_REV_SUFFIX}"
    exit 1
  fi
done

az containerapp revision label swap   --name "${APP_NAME}"   --resource-group "${RG_NAME}"   --source canary   --target stable

az containerapp ingress traffic set   --name "${APP_NAME}"   --resource-group "${RG_NAME}"   --label-weight stable=100

OLD_REVS=$(az containerapp revision list   --name "${APP_NAME}"   --resource-group "${RG_NAME}"   --query "sort_by([?properties.active], &properties.createdTime)[:-5].name" -o tsv)

for REV in ${OLD_REVS}; do
  az containerapp revision deactivate --name "${APP_NAME}" --resource-group "${RG_NAME}" --revision "${REV}"
done
