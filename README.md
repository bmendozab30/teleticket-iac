# Teleticket IaC — Arquitectura 100% Serverless en AWS con Terraform

Infraestructura como Código (IaC) diseñada con **Terraform >= 1.6** y **AWS Provider ~> 5.0** en la región **`us-east-1` (N. Virginia)** para soportar ventas masivas de entradas tipo Teleticket: costo mínimo en tráfico valle (1,500–2,500 usuarios) y escalado elástico sin sobreventa durante picos de preventa (50,000+ usuarios concurrentes).

---

## Arquitectura General

```mermaid
flowchart LR
  U["Usuarios / Bots"] -->|HTTPS 443| WAF["AWS WAFv2\n(CLOUDFRONT us-east-1)"]
  WAF --> CF["CloudFront\n(TLS 1.2+ / Headers)"]
  CF -->|"/static/* (OAC)"| S3W["S3 Privado Web\n+ Sala de Espera"]
  CF -->|"/api/* + X-Origin-Verify"| APIGW["API Gateway REST\n(Throttling)"]
  APIGW -->|Valida JWT| COG["Amazon Cognito"]
  APIGW -->|AWS_PROXY| LRES["Lambda reservar-compra\n(Subred Privada App)"]

  LRES -->|TCP 6379 TLS| REDIS["ElastiCache Redis Multi-AZ\n(Subred Privada Datos)"]
  LRES -->|Interface EP| SQSO["SQS FIFO Ordenes\n(KMS + Deduplicacion)"]
  SQSO -->|Tras 3 fallos| DLQO["SQS DLQ Ordenes"]

  SQSO -->|Event Source Mapping| LPRO["Lambda procesa-compra\n(Reserved Concurrency)"]
  LPRO -->|Interface EP| SM["Secrets Manager\n(Niubiz / Izipay)"]
  LPRO -->|NAT GW -> IGW 443| PAY["Pasarela de Pagos\n(Niubiz / Izipay)"]
  LPRO -->|Gateway EP Gratis| DDB["DynamoDB On-Demand\n(PITR + KMS)"]
  LPRO --> SQSN["SQS Notificaciones\n(KMS)"]
  SQSN -->|Tras 3 fallos| DLQN["SQS DLQ Notificaciones"]

  SQSN -->|Event Source Mapping| LNOT["Lambda notificaciones\n(Fuera de VPC)"]
  LNOT --> S3P["S3 Plantillas HTML\n(Privado + KMS)"]
  LNOT --> SES["Amazon SES"]
```

### Decisiones de Diseño Clave
- **100% Serverless (cero EC2 Bastion, cero SSH 22, sin AppSync, sin AWS Backup redundante).**
- **Prevención de sobreventa:** `Lambda reservar-compra` realiza el *hold* atómico de 10 minutos / cola virtual en **ElastiCache Redis Multi-AZ** y encola la orden deduplicada en **SQS FIFO**.
- **Protección de pasarela externa:** `Lambda procesa-compra` utiliza **`reserved_concurrent_executions`** para controlar la presión sobre Niubiz/Izipay y aísla fallos en DLQ tras 3 intentos.
- **FinOps en red:**
  - **Gateway Endpoints gratuitos** para **S3** y **DynamoDB**.
  - **Interface Endpoints** únicamente para **SQS** y **Secrets Manager**.
  - **`Lambda notificaciones` desplegada fuera de la VPC** (sin `vpc_config`), evitando consumo de NAT Gateway e Interface Endpoints al leer S3 Plantillas y enviar por Amazon SES.

---

## Estructura del Repositorio

```text
.
├── .github/workflows/terraform-ci.yml   # Pipeline CI: fmt, validate, Checkov, Infracost y plan
├── env/
│   ├── dev.tfvars                       # Perfil economico FinOps (1 NAT GW, cache.t4g.micro)
│   └── prod.tfvars                      # Perfil HA Multi-AZ (2 NAT GWs, cache.r6g.large)
├── modules/
│   ├── network/                         # VPC 10.10.0.0/16 Multi-AZ, 6 subredes, NAT, Endpoints, Flow Logs
│   ├── security_obs/                    # KMS unificado, Secrets Manager, CloudWatch Logs/Alarmas, IAM, SGs
│   ├── edge/                            # S3 OAC, WAFv2 CLOUDFRONT, CloudFront, API Gateway REST, Cognito
│   ├── compute/                         # 3 Lambdas Python (archive_file) + Event Source Mappings SQS
│   └── async_data/                      # Redis Multi-AZ, SQS FIFO/Notif + DLQs, DynamoDB PITR, S3 Plantillas, SES
├── src/
│   ├── reservar_compra/handler.py       # Stub Python Lambda reservar-compra
│   ├── procesa_compra/handler.py        # Stub Python Lambda procesa-compra
│   └── notificaciones/handler.py        # Stub Python Lambda notificaciones
├── infracost.yml                        # Configuracion FinOps dev y prod
├── main.tf                              # Orquestacion aciclica de los 5 modulos
├── outputs.tf                           # Outputs consolidados de entrada, computo y datos
├── providers.tf                         # Provider AWS us-east-1 con default_tags obligatorios
├── variables.tf                         # Variables tipadas con validaciones
└── versions.tf                          # Terraform >= 1.6, providers aws/archive/random y backend comentado
```

---

## Seguridad y Cumplimiento Checkov

- **Cifrado unificado con KMS:** clave CMK con rotación automática anual (`enable_key_rotation = true`) y política acotada para S3, SQS, DynamoDB, ElastiCache Redis, Secrets Manager, CloudWatch Logs y CloudFront OAC.
- **Security Groups encadenados (defensa en profundidad):**
  - `sg-lambda`: cero ingreso; egreso únicamente TCP `6379` hacia `sg-redis`, HTTPS `443` hacia `sg-endpoints` y salida HTTPS `443` hacia NAT/Gateway Endpoints.
  - `sg-redis`: ingreso TCP `6379` TLS exclusivamente desde `sg-lambda`.
  - `sg-endpoints`: ingreso HTTPS `443` exclusivamente desde `sg-lambda`.
  - `aws_default_security_group`: bloqueado sin reglas.
- **IAM de mínimo privilegio:** 1 rol dedicado por Lambda sin wildcards `*` en recursos de políticas inline.
- **Perímetro:** WAFv2 (`RateLimitByIP`, `CommonRuleSet`, `KnownBadInputsRuleSet`, `AmazonIpReputationList`, `AnonymousIpList`) + logging cifrado, CloudFront con cabeceras HSTS/CSP/XFO, S3 privado con OAC y API Gateway con Cognito JWT + `X-Origin-Verify`.
- **Observabilidad:** VPC Flow Logs, WAF Logs, API Gateway Access Logs y Lambda JSON Logs cifrados con KMS (retención 30 días), X-Ray activo y alarmas CloudWatch sobre ambas DLQ.

### Excepciones Checkov Justificadas (Arquitectura / FinOps)
Toda regla de Checkov que contradice explícitamente las decisiones FinOps o serverless del proyecto está documentada en línea con `# checkov:skip=...`:
- `CKV_AWS_338`: retención de CloudWatch Logs fijada en 30 días (en lugar de 365 días) por política FinOps.
- `CKV_AWS_117`: `Lambda notificaciones` opera intencionalmente fuera de VPC para eliminar costos de NAT/Endpoints.
- `CKV_AWS_120` / `CKV_AWS_225`: caché de API Gateway deshabilitada en `POST /api/reservas` para evitar sobreventa y costo fijo innecesario.
- `CKV_AWS_144` / `CKV_AWS_310`: arquitectura estricta single-region en `us-east-1` sin replicación cross-region.
- `CKV2_AWS_42` / `CKV_AWS_174`: certificado por defecto de CloudFront para operar sin exigir dominio comprado en Route 53 (TLS 1.2 exigido hacia API Gateway).
- `CKV2_AWS_57`: pasarela de pagos externa (Niubiz/Izipay) no soporta rotación automática nativa vía Lambda.

---

## Estrategia FinOps (`env/dev.tfvars` vs `env/prod.tfvars`)

| Componente | `env/dev.tfvars` (FinOps) | `env/prod.tfvars` (HA / 50k+) |
| :--- | :--- | :--- |
| NAT Gateways (`single_nat_gateway`) | `true` (1 NAT Gateway) | `false` (2 NAT Gateways Multi-AZ) |
| ElastiCache Redis | `cache.t4g.micro` (2 nodos: 1 primario + 1 réplica) | `cache.r6g.large` (3 nodos: 1 primario + 2 réplicas) |
| Redis Multi-AZ + Failover | Habilitado (`true`) | Habilitado (`true`) |
| `procesa-compra` Reserved Concurrency | `10` | `100` |
| WAFv2 Rate Limit (5 min / IP) | `1,000` | `2,000` |
| API Gateway Throttling (burst / rate) | `200` / `500` | `2,500` / `5,000` |
| DynamoDB | On-Demand (`PAY_PER_REQUEST`) + PITR | On-Demand (`PAY_PER_REQUEST`) + PITR |
| Lambda Arquitectura | `arm64` (Graviton2) | `arm64` (Graviton2) |

---

## Pipeline CI/CD (GitHub Actions)

Definido en [`.github/workflows/terraform-ci.yml`](.github/workflows/terraform-ci.yml) con permisos mínimos (`contents: read`):
1. **`fmt-and-validate`**: ejecuta `terraform fmt -check -recursive`, `terraform init -backend=false` y `terraform validate`.
2. **`security-checkov`**: análisis estático con `bridgecrewio/checkov-action@v12` (`soft_fail: false`).
3. **`finops-infracost`**: estima costos usando `env/dev.tfvars` y publica/actualiza comentario automático en cada Pull Request cuando `INFRACOST_API_KEY` está configurado.
4. **`terraform-plan`**: ejecuta `terraform plan -var-file=env/dev.tfvars` únicamente cuando existen los secrets `AWS_ACCESS_KEY_ID` y `AWS_SECRET_ACCESS_KEY` (con soporte opcional para `AWS_SESSION_TOKEN`); si no están presentes, se omite limpiamente sin fallar.

---

## Comandos de Ejecución Local

### 1. Formato y validación sin credenciales AWS
```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
```

### 2. Planificación por entorno (requiere credenciales AWS en `us-east-1`)
```bash
# Entorno DEV (FinOps)
terraform plan -var-file=env/dev.tfvars -out=tfplan-dev

# Entorno PROD (Multi-AZ completo)
terraform plan -var-file=env/prod.tfvars -out=tfplan-prod
```

### 3. Despliegue y destrucción controlada (DEV)
```bash
terraform apply tfplan-dev
terraform destroy -var-file=env/dev.tfvars
```

### 4. Auditoría de seguridad y FinOps local (opcional)
```bash
# Checkov
checkov -d . --framework terraform --compact --quiet

# Infracost (DEV vs PROD)
infracost breakdown --path=. --terraform-var-file=env/dev.tfvars
infracost breakdown --config-file=infracost.yml
```
