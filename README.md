# Orders Capstone — microservicio DevOps/SRE end-to-end (GCP)

Producto de demostración que integra todo el stack de un Senior DevOps/SRE en GCP.

## Arquitectura
```
Cliente -> [API Orders] --guarda--> Cloud SQL (Postgres)
              |
              +--publica "order.created"--> Pub/Sub
                                               |
                                       [Worker] --consume (idempotente)--> Cloud SQL
   Todo instrumentado con OpenTelemetry -> Cloud Trace / Monitoring -> SLO
```

## Componentes
- **API** (`src/api.js`): `POST /orders`, `GET /orders/:id`, `GET /healthz`.
- **Worker** (`src/worker.js`): consume el evento y procesa la orden de forma **idempotente**.
- **OTel** (`src/otel.js`): auto-instrumentación (Express, pg, Pub/Sub) → Cloud Trace.

## Stack que ejercita
GKE · Cloud SQL (backups/PITR) · Pub/Sub (idempotencia) · Terraform · GitHub Actions (Checkov/Trivy) · Argo Rollouts (canary) · OpenTelemetry + SLO.

## Correr local
```bash
npm install
cp .env.example .env   # ajusta credenciales
npm run api            # o: npm run worker
```
