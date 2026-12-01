// Worker: consume "order.created" de Pub/Sub y procesa la orden de forma IDEMPOTENTE.
const { pubsub } = require('./pubsub');
const { pool, initSchema } = require('./db');

const SUBSCRIPTION = process.env.PUBSUB_SUBSCRIPTION || 'order-created-worker';

async function handleMessage(message) {
  const eventId = message.attributes.eventId;            // clave de negocio (idempotencia)
  const order = JSON.parse(message.data.toString());
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // IDEMPOTENCIA: si el evento ya fue procesado, el INSERT no hace nada (ON CONFLICT).
    const ins = await client.query(
      'INSERT INTO processed_events (event_id) VALUES ($1) ON CONFLICT DO NOTHING',
      [eventId]
    );
    if (ins.rowCount === 0) {
      console.log(`evento ${eventId} ya procesado -> skip (idempotente)`);
      await client.query('COMMIT');
      return message.ack();
    }

    // Procesamiento real: marca la orden como 'processed'.
    await client.query("UPDATE orders SET status = 'processed' WHERE id = $1", [order.id]);
    await client.query('COMMIT');
    console.log(`orden ${order.id} procesada (evento ${eventId})`);
    message.ack();                                        // confirma -> Pub/Sub no reentrega
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('error procesando, nack (reintento)', err);
    message.nack();                                       // at-least-once: se reintenta
  } finally {
    client.release();
  }
}

initSchema()
  .then(() => {
    const sub = pubsub.subscription(SUBSCRIPTION);
    sub.on('message', handleMessage);
    sub.on('error', (e) => console.error('error en la subscription', e));
    console.log(`Worker escuchando en subscription ${SUBSCRIPTION}`);
  })
  .catch((e) => { console.error('no se pudo iniciar el worker', e); process.exit(1); });
