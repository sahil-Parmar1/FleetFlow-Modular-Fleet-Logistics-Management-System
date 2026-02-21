const express = require('express');
const { body, param, validationResult } = require('express-validator');
const { pool } = require('../db/connection');
const { authenticate, requireRole } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

router.get('/available', async (req, res) => {
  try {
    const { vehicle_type } = req.query;
    let sql = `
      SELECT v.*, vt.name AS vehicle_type_name
      FROM vehicles v
      JOIN vehicle_types vt ON v.vehicle_type_id = vt.id
      WHERE v.status = 'available'
    `;
    const params = [];
    if (vehicle_type) { sql += ' AND vt.name = ?'; params.push(vehicle_type); }
    sql += ' ORDER BY v.name';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/', async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT v.*, vt.name AS vehicle_type_name
      FROM vehicles v
      JOIN vehicle_types vt ON v.vehicle_type_id = vt.id
      ORDER BY v.name
    `);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/:id', param('id').isInt(), async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });
    const [rows] = await pool.query(`
      SELECT v.*, vt.name AS vehicle_type_name
      FROM vehicles v
      JOIN vehicle_types vt ON v.vehicle_type_id = vt.id
      WHERE v.id = ?
    `, [req.params.id]);
    if (!rows.length) return res.status(404).json({ error: 'Vehicle not found.' });
    res.json(rows[0]);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post(
  '/',
  requireRole('manager', 'dispatcher'),
  [
    body('name').trim().notEmpty(),
    body('license_plate').trim().notEmpty(),
    body('vehicle_type_id').isInt(),
    body('max_load_capacity_kg').isFloat({ min: 0 }),
    body('model').optional().trim(),
    body('odometer_km').optional().isFloat({ min: 0 }),
    body('acquisition_cost').optional().isFloat({ min: 0 }),
    body('acquired_at').optional().isISO8601(),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const {
        name, model, license_plate, vehicle_type_id, max_load_capacity_kg,
        odometer_km = 0, acquisition_cost, acquired_at,
      } = req.body;

      const [result] = await pool.query(
        `INSERT INTO vehicles (name, model, license_plate, vehicle_type_id, max_load_capacity_kg, odometer_km, acquisition_cost, acquired_at, status)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'available')`,
        [name, model || null, license_plate, vehicle_type_id, max_load_capacity_kg, odometer_km, acquisition_cost || null, acquired_at || null]
      );
      const [newRow] = await pool.query(`
        SELECT v.*, vt.name AS vehicle_type_name FROM vehicles v
        JOIN vehicle_types vt ON v.vehicle_type_id = vt.id WHERE v.id = ?
      `, [result.insertId]);
      res.status(201).json(newRow[0]);
    } catch (err) {
      if (err.code === 'ER_DUP_ENTRY') return res.status(400).json({ error: 'License plate already exists.' });
      res.status(500).json({ error: err.message });
    }
  }
);

router.patch(
  '/:id',
  requireRole('manager', 'dispatcher'),
  [
    param('id').isInt(),
    body('name').optional().trim().notEmpty(),
    body('model').optional().trim(),
    body('license_plate').optional().trim().notEmpty(),
    body('vehicle_type_id').optional().isInt(),
    body('max_load_capacity_kg').optional().isFloat({ min: 0 }),
    body('odometer_km').optional().isFloat({ min: 0 }),
    body('status').optional().isIn(['available', 'on_trip', 'in_shop', 'out_of_service']),
    body('acquisition_cost').optional().isFloat({ min: 0 }),
    body('acquired_at').optional().isISO8601(),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const allowed = ['name', 'model', 'license_plate', 'vehicle_type_id', 'max_load_capacity_kg', 'odometer_km', 'status', 'acquisition_cost', 'acquired_at'];
      const updates = {};
      allowed.forEach(k => { if (req.body[k] !== undefined) updates[k] = req.body[k]; });
      if (Object.keys(updates).length === 0) return res.status(400).json({ error: 'No fields to update.' });

      const setClause = Object.keys(updates).map(k => `${k} = ?`).join(', ');
      const values = [...Object.values(updates), req.params.id];
      await pool.query(`UPDATE vehicles SET ${setClause} WHERE id = ?`, values);

      const [rows] = await pool.query(`
        SELECT v.*, vt.name AS vehicle_type_name FROM vehicles v
        JOIN vehicle_types vt ON v.vehicle_type_id = vt.id WHERE v.id = ?
      `, [req.params.id]);
      if (!rows.length) return res.status(404).json({ error: 'Vehicle not found.' });
      res.json(rows[0]);
    } catch (err) {
      if (err.code === 'ER_DUP_ENTRY') return res.status(400).json({ error: 'License plate already exists.' });
      res.status(500).json({ error: err.message });
    }
  }
);

router.delete('/:id', requireRole('manager'), param('id').isInt(), async (req, res) => {
  try {
    const [r] = await pool.query('UPDATE vehicles SET status = ? WHERE id = ?', ['out_of_service', req.params.id]);
    if (r.affectedRows === 0) return res.status(404).json({ error: 'Vehicle not found.' });
    res.json({ message: 'Vehicle marked out of service.' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
