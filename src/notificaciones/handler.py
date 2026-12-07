"""Lambda stub: notificaciones (FUERA de VPC — FinOps cero costo NAT/Endpoints).

Consumida desde SQS Notificaciones. Lee plantillas HTML desde S3 Plantillas y envia el
comprobante/entrada al comprador a traves de Amazon SES.
"""

import json
import logging
import os

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def lambda_handler(event: dict, context) -> dict:
    records = event.get("Records", [])
    logger.info(
        json.dumps(
            {
                "service": "notificaciones",
                "environment": os.getenv("ENVIRONMENT", "dev"),
                "records_count": len(records),
                "sender": os.getenv("SES_SENDER_EMAIL", ""),
                "request_id": getattr(context, "aws_request_id", "local"),
            }
        )
    )

    return {
        "batchItemFailures": [],
    }
