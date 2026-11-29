import datetime
import json
import logging
import os
import azure.functions as func
from azure.identity import DefaultAzureCredential
from azure.storage.blob import BlobServiceClient

app = func.FunctionApp()

STORAGE_ACCOUNT_URL = os.environ.get("EVIDENCE_STORAGE_URL", "https://stmrprodevidence01.blob.core.windows.net")
CONTAINER_NAME = "emergency-audits"


@app.timer_trigger(schedule="0 0 * * * *", arg_name="timer", run_on_startup=False)
def reconcile_emergency_changes(timer: func.TimerRequest) -> None:
    credential = DefaultAzureCredential()
    blob_service = BlobServiceClient(account_url=STORAGE_ACCOUNT_URL, credential=credential)
    container_client = blob_service.get_container_client(CONTAINER_NAME)

    now_utc = datetime.datetime.now(datetime.timezone.utc)
    overdue_services = []

    for blob in container_client.list_blobs():
        if not blob.name.endswith(".json"):
            continue
        raw_bytes = container_client.download_blob(blob.name).readall()
        record = json.loads(raw_bytes.decode("utf-8"))

        if record.get("reconciliationStatus") == "PENDING":
            due_dt = datetime.datetime.fromisoformat(record["reconciliationDueUtc"].replace("Z", "+00:00"))
            if now_utc > due_dt:
                overdue_services.append({
                    "serviceName": record["serviceName"],
                    "incidentTicketId": record["incidentTicketId"],
                    "pipelineRunId": record["pipelineRunId"],
                    "dueUtc": record["reconciliationDueUtc"]
                })
                logging.error(
                    "OVERDUE RECONCILIATION: Service=%s Incident=%s Run=%s",
                    record["serviceName"],
                    record["incidentTicketId"],
                    record["pipelineRunId"]
                )

    if overdue_services:
        logging.warning("Total overdue emergency reconciliations detected: %d", len(overdue_services))
