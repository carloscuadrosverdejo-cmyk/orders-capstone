// Bootstrap de OpenTelemetry.
// Se carga ANTES que la app con:  node -r ./src/otel.js src/api.js
// La auto-instrumentacion traza Express, pg (Postgres) y Pub/Sub sin tocar el codigo de negocio.
const { NodeSDK } = require('@opentelemetry/sdk-node');
const { getNodeAutoInstrumentations } = require('@opentelemetry/auto-instrumentations-node');
const { TraceExporter } = require('@google-cloud/opentelemetry-cloud-trace-exporter');
const { resourceFromAttributes } = require('@opentelemetry/resources');
const { ATTR_SERVICE_NAME } = require('@opentelemetry/semantic-conventions');

const sdk = new NodeSDK({
  resource: resourceFromAttributes({
    [ATTR_SERVICE_NAME]: process.env.OTEL_SERVICE_NAME || 'orders-service',
  }),
  traceExporter: new TraceExporter(),              // exporta a Google Cloud Trace
  instrumentations: [getNodeAutoInstrumentations()],
});

sdk.start();
console.log('OpenTelemetry iniciado (exporta a Cloud Trace)');

process.on('SIGTERM', () => sdk.shutdown().finally(() => process.exit(0)));
