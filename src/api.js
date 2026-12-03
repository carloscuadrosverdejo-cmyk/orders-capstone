// API de ordenes: crea una orden, la guarda en Postgres y publica "order.created" en Pub/Sub.
const express = require('express');
const crypto = require('crypto');
const { pool, initSchema } = require('./db');
const { publishOrderCreated } = require('./pubsub');

const app = express();
app.use(express.json());

// Health check para las probes de Kubernetes
app.get('/healthz', (_req, res) => res.json({ status: 'ok', version: 'v3-canary' }));

// Crear orden
app.post('/orders', async (req, res) => {
  const id = crypto.randomUUID();
  const item = (req.body && req.body.item) || 'unknown';
  try {
    await pool.query('INSERT INTO orders (id, item) VALUES ($1, $2)', [id, item]);
    await publishOrderCreated({ id, item }); // evento asincrono -> lo consume el worker
    res.status(201).json({ id, item, status: 'created' });
  } catch (err) {
    console.error('error creando orden', err);
    res.status(500).json({ error: 'internal' });
  }
});

// Consultar orden
app.get('/orders/:id', async (req, res) => {
  try {
    const { rows } = await pool.query('SELECT * FROM orders WHERE id = $1', [req.params.id]);
    if (rows.length === 0) return res.status(404).json({ error: 'not found' });
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'internal' });
  }
});

const port = process.env.PORT || 8080;
initSchema()
  .then(() => app.listen(port, () => console.log(`API orders escuchando en :${port}`)))
  .catch((e) => { console.error('no se pudo iniciar el esquema', e); process.exit(1); });
