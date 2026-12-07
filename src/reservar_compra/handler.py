"""Lambda stub: reservar-compra (VPC privada de aplicacion).

Recibe solicitudes autenticadas desde API Gateway (JWT Cognito + X-Origin-Verify),
ejecuta el hold atomico de 10 minutos en ElastiCache Redis Multi-AZ y encola la orden
en SQS FIFO a traves del VPC Interface Endpoint.
"""

import json
import logging
import os

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def lambda_handler(event: dict, context) -> dict:
    headers = {k.lower(): v for k, v in (event.get("headers") or {}).items()}
    if not headers.get("x-origin-verify"):
        return {
            "statusCode": 403,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({"error": "Missing X-Origin-Verify header"}),
        }

    logger.info(
        json.dumps(
            {
                "service": "reservar-compra",
                "environment": os.getenv("ENVIRONMENT", "dev"),
                "request_id": getattr(context, "aws_request_id", "local"),
            }
        )
    )

    return {
        "statusCode": 202,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(
            {
                "status": "RESERVED_PENDING_PAYMENT",
                "message": "Reserva registrada en cola de procesamiento.",
            }
        ),
    }
