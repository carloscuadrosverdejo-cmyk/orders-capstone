// Cliente de Pub/Sub y helper para publicar el evento "order.created".
const { PubSub } = require('@google-cloud/pubsub');

const pubsub = new PubSub();
const TOPIC = process.env.PUBSUB_TOPIC || 'order-created';

async function publishOrderCreated(order) {
  const data = Buffer.from(JSON.stringify(order));
  // eventId = CLAVE DE IDEMPOTENCIA DE NEGOCIO (no el messageId de Pub/Sub, que cambia por publicacion).
  const attributes = { eventId: order.id, type: 'order.created' };
  return pubsub.topic(TOPIC).publishMessage({ data, attributes });
}

module.exports = { pubsub, publishOrderCreated, TOPIC };
