// =============================================================
//  AEROPUERTO API — index.js
//  Node.js + Express + mysql2
//  Formato de respuesta: { "data": [...], "total": N }
// =============================================================
require('dotenv').config();
const express = require('express');
const mysql   = require('mysql2/promise');
const cors    = require('cors');

const app  = express();
const PORT = 3000;

app.use(cors());
app.use(express.json());

// ── Pool de conexiones ────────────────────────────────────────


const pool = mysql.createPool({
  host    : process.env.DB_HOST,
  user    : process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit   : 10,
});

// ── Helper: formato estándar de respuesta ─────────────────────
const ok    = (res, data)    => res.json({ data, total: Array.isArray(data) ? data.length : 1 });
const fail  = (res, msg, code = 400) => res.status(code).json({ data: [], total: 0, error: msg });

// =============================================================
//  VISTAS
// =============================================================

// GET /vuelos/hoy
app.get('/vuelos/hoy', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM vuelos_del_dia');
    ok(res, rows);
  } catch (e) {
    fail(res, e.message, 500);
  }
});

// GET /pasajeros/frecuentes
app.get('/pasajeros/frecuentes', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM pasajeros_frecuentes');
    ok(res, rows);
  } catch (e) {
    fail(res, e.message, 500);
  }
});

// GET /aeronaves/mantenimiento
app.get('/aeronaves/mantenimiento', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM aeronaves_en_mantenimiento');
    ok(res, rows);
  } catch (e) {
    fail(res, e.message, 500);
  }
});

// =============================================================
//  STORED PROCEDURES — CONSULTA
// =============================================================

// GET /estadisticas/:anio/:mes
app.get('/estadisticas/:anio/:mes', async (req, res) => {
  const { anio, mes } = req.params;
  try {
    const [rows] = await pool.query('CALL sp_estadisticas_puntualidad(?, ?)', [anio, mes]);
    ok(res, rows[0]); // CALL devuelve array de resultsets, el primero es el SELECT
  } catch (e) {
    fail(res, e.message, 500);
  }
});

// =============================================================
//  STORED PROCEDURES — MUTACIÓN
// =============================================================

// POST /reservaciones
// Body: { vuelo_id, pasajero_id, clase, asiento, precio, metodo_pago }
app.post('/reservaciones', async (req, res) => {
  const { vuelo_id, pasajero_id, clase, asiento, precio, metodo_pago } = req.body;

  if (!vuelo_id || !pasajero_id || !clase || !precio) {
    return fail(res, 'Faltan campos obligatorios: vuelo_id, pasajero_id, clase, precio');
  }

  try {
    // OUT params en mysql2: se leen con SELECT @var después del CALL
    await pool.query(
      'CALL sp_proceso_reservacion(?, ?, ?, ?, ?, ?, @res_id, @msg)',
      [vuelo_id, pasajero_id, clase, asiento || null, precio, metodo_pago || null]
    );
    const [[{ res_id, msg }]] = await pool.query(
      'SELECT @res_id AS res_id, @msg AS msg'
    );

    if (res_id === -1) return fail(res, msg);
    ok(res, [{ reservacion_id: res_id, mensaje: msg }]);
  } catch (e) {
    fail(res, e.message, 500);
  }
});

// POST /checkin/:reservacion_id
// Body: { pasaporte }
app.post('/checkin/:reservacion_id', async (req, res) => {
  const { reservacion_id } = req.params;
  const { pasaporte } = req.body;

  if (!pasaporte) return fail(res, 'Falta el campo: pasaporte');

  try {
    await pool.query(
      'CALL sp_checkin_pasajero(?, ?, @msg)',
      [reservacion_id, pasaporte]
    );
    const [[{ msg }]] = await pool.query('SELECT @msg AS msg');

    if (msg.startsWith('Error')) return fail(res, msg);
    ok(res, [{ mensaje: msg }]);
  } catch (e) {
    fail(res, e.message, 500);
  }
});

// POST /tripulacion/asignar
// Body: { vuelo_id }
app.post('/tripulacion/asignar', async (req, res) => {
  const { vuelo_id } = req.body;

  if (!vuelo_id) return fail(res, 'Falta el campo: vuelo_id');

  try {
    const [rows] = await pool.query('CALL sp_asignar_tripulacion(?)', [vuelo_id]);
    ok(res, rows[0]);
  } catch (e) {
    fail(res, e.message, 500);
  }
});

// =============================================================
//  ARRANCAR SERVIDOR
// =============================================================
app.listen(PORT, () => {
  console.log(`Aeropuerto API corriendo en http://localhost:${PORT}`);
});
