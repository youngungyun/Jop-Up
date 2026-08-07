"""AWS SQS jobs consumed by the local GPU AI computer."""

from __future__ import annotations

import json
import logging
import os
import tempfile
import threading
from contextlib import contextmanager
from pathlib import Path
from typing import Any, Iterator

import boto3


logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO"),
    format="%(asctime)s %(levelname)s %(name)s %(message)s",
)
logger = logging.getLogger("jobup-ai-worker")


def _required_env(name: str) -> str:
    value = os.getenv(name, "").strip()
    if not value:
        raise RuntimeError(f"Required environment variable is missing: {name}")
    return value


REGION = os.getenv("AWS_REGION", "ap-northeast-2")
ARTIFACT_BUCKET = _required_env("AI_ARTIFACT_BUCKET")
JOB_QUEUE_URL = _required_env("AI_JOB_QUEUE_URL")
RESULT_QUEUE_URL = _required_env("AI_RESULT_QUEUE_URL")
POLL_WAIT_SECONDS = int(os.getenv("AI_WORKER_POLL_WAIT_SECONDS", "20"))
VISIBILITY_TIMEOUT_SECONDS = int(
    os.getenv("AI_WORKER_VISIBILITY_TIMEOUT_SECONDS", "300")
)
MAX_ATTEMPTS = int(os.getenv("AI_WORKER_MAX_ATTEMPTS", "3"))

s3 = boto3.client("s3", region_name=REGION)
sqs = boto3.client("sqs", region_name=REGION)


@contextmanager
def _visibility_heartbeat(receipt_handle: str) -> Iterator[None]:
    """Keep a long OCR/STT job invisible while the GPU is processing it."""
    stopped = threading.Event()
    interval = max(30, VISIBILITY_TIMEOUT_SECONDS // 2)

    def extend() -> None:
        while not stopped.wait(interval):
            try:
                sqs.change_message_visibility(
                    QueueUrl=JOB_QUEUE_URL,
                    ReceiptHandle=receipt_handle,
                    VisibilityTimeout=VISIBILITY_TIMEOUT_SECONDS,
                )
            except Exception:
                logger.exception("Could not extend SQS visibility timeout")

    thread = threading.Thread(target=extend, name="sqs-visibility-heartbeat", daemon=True)
    thread.start()
    try:
        yield
    finally:
        stopped.set()
        thread.join(timeout=2)


def _process(job: dict[str, Any], local_path: Path) -> dict[str, Any]:
    job_type = str(job.get("type", "")).upper()
    if job_type == "STT":
        from app.STT import transcribe

        return transcribe(local_path)
    if job_type == "OCR":
        from app.OCR import extract_certificate_names, extract_text

        texts = extract_text(local_path, crop_body=bool(job.get("cropBody", True)))
        return {"certificate_names": extract_certificate_names(texts)}
    raise ValueError(f"Unsupported AI job type: {job_type}")


def _send_result(job_id: str, status: str, **payload: Any) -> None:
    body = {"jobId": job_id, "status": status, **payload}
    sqs.send_message(
        QueueUrl=RESULT_QUEUE_URL,
        MessageBody=json.dumps(body, ensure_ascii=False),
    )


def _handle(message: dict[str, Any]) -> None:
    receipt_handle = message["ReceiptHandle"]
    receive_count = int(message.get("Attributes", {}).get("ApproximateReceiveCount", "1"))
    job: dict[str, Any] = json.loads(message["Body"])
    job_id = str(job["jobId"])
    bucket = str(job.get("bucket") or ARTIFACT_BUCKET)
    key = str(job["key"])
    suffix = Path(str(job.get("filename", "input.bin"))).suffix

    logger.info("Processing job_id=%s type=%s attempt=%d", job_id, job.get("type"), receive_count)
    temp_path: Path | None = None
    try:
        with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as temp_file:
            temp_path = Path(temp_file.name)
        s3.download_file(bucket, key, str(temp_path))
        with _visibility_heartbeat(receipt_handle):
            result = _process(job, temp_path)
        _send_result(job_id, "SUCCEEDED", result=result)
        try:
            s3.delete_object(Bucket=bucket, Key=key)
        except Exception:
            logger.warning("Could not remove processed input job_id=%s", job_id, exc_info=True)
        sqs.delete_message(QueueUrl=JOB_QUEUE_URL, ReceiptHandle=receipt_handle)
        logger.info("Completed job_id=%s", job_id)
    except Exception as error:
        logger.exception("Failed job_id=%s attempt=%d", job_id, receive_count)
        if receive_count >= MAX_ATTEMPTS:
            _send_result(
                job_id,
                "FAILED",
                error={"code": type(error).__name__, "message": str(error)[:1000]},
            )
            sqs.delete_message(QueueUrl=JOB_QUEUE_URL, ReceiptHandle=receipt_handle)
        else:
            sqs.change_message_visibility(
                QueueUrl=JOB_QUEUE_URL,
                ReceiptHandle=receipt_handle,
                VisibilityTimeout=5,
            )
    finally:
        if temp_path is not None:
            temp_path.unlink(missing_ok=True)


def run() -> None:
    logger.info("Worker started region=%s queue=%s", REGION, JOB_QUEUE_URL.rsplit("/", 1)[-1])
    while True:
        response = sqs.receive_message(
            QueueUrl=JOB_QUEUE_URL,
            MaxNumberOfMessages=1,
            WaitTimeSeconds=POLL_WAIT_SECONDS,
            VisibilityTimeout=VISIBILITY_TIMEOUT_SECONDS,
            AttributeNames=["ApproximateReceiveCount"],
        )
        for message in response.get("Messages", []):
            try:
                _handle(message)
            except Exception:
                # A malformed message must not terminate the long-running worker.
                logger.exception("Could not decode or handle SQS message")


if __name__ == "__main__":
    run()
