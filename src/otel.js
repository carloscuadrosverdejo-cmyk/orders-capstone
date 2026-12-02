// Bootstrap de OpenTelemetry.
// Se carga ANTES que la app con:  node -r ./src/otel.js src/api.js
// La auto-instrumentacion traza Express, pg (Postgres) y Pub/Sub sin tocar el codigo de negocio.
// El nombre del servicio lo toma del env var OTEL_SERVICE_NAME (lo setea el Deployment).
const { NodeSDK } = require('@opentelemetry/sdk-node');
const { getNodeAutoInstrumentations } = require('@opentelemetry/auto-instrumentations-node');
const { TraceExporter } = require('@google-cloud/opentelemetry-cloud-trace-exporter');

const sdk = new NodeSDK({
  traceExporter: new TraceExporter(), // exporta a Google Cloud Trace
  instrumentations: [getNodeAutoInstrumentations()],
});

sdk.start();
console.log('OpenTelemetry iniciado (exporta a Cloud Trace)');

process.on('SIGTERM', () => sdk.shutdown().finally(() => process.exit(0)));
