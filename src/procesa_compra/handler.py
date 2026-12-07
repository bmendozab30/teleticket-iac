"""Lambda stub: procesa-compra (VPC privada de aplicacion, Reserved Concurrency).

Consumida desde SQS FIFO de ordenes. Lee credenciales de Niubiz/Izipay en Secrets Manager
via Interface Endpoint, ejecuta el cobro HTTPS 443 via NAT Gateway, confirma la venta en
DynamoDB via Gateway Endpoint y encola la notificacion en SQS Notificaciones.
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
                "service": "procesa-compra",
                "environment": os.getenv("ENVIRONMENT", "dev"),
                "records_count": len(records),
                "request_id": getattr(context, "aws_request_id", "local"),
            }
        )
    )

    return {
        "batchItemFailures": [],
    }
