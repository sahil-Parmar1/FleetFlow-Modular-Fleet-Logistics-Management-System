const express = require('express');
const { body, param, validationResult } = require('express-validator');
const { pool } = require('../db/connection');
const { authenticate, requireRole } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

router.get('/', async (req, res) => {
  try {
    const { status } = req.query;
    let sql = `
      SELECT t.*, v.name AS vehicle_name, v.license_plate, v.max_load_capacity_kg,
             d.full_name AS driver_name, d.license_number AS driver_license
      FROM trips t
      JOIN vehicles v ON t.vehicle_id = v.id
      JOIN drivers d ON t.driver_id = d.id
      WHERE 1=1
    `;
    const params = [];
    if (status) {
      sql += ' AND t.status = ?';
      params.push(status);
    }
    sql += ' ORDER BY t.created_at DESC';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/:id', param('id').isInt(), async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT t.*, v.name AS vehicle_name, v.license_plate, v.max_load_capacity_kg, v.odometer_km AS vehicle_odometer,
             d.full_name AS driver_name, d.license_number
      FROM trips t
      JOIN vehicles v ON t.vehicle_id = v.id
      JOIN drivers d ON t.driver_id = d.id
      WHERE t.id = ?
    `, [req.params.id]);
    if (!rows.length) return res.status(404).json({ error: 'Trip not found.' });
    res.json(rows[0]);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post(
  '/',
  requireRole('dispatcher', 'manager'),
  [
    body('vehicle_id').isInt(),
    body('driver_id').isInt(),
    body('cargo_weight_kg').isFloat({ min: 0 }),
    body('origin').optional().trim(),
    body('destination').optional().trim(),
    body('cargo_id').optional().isInt(),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const { vehicle_id, driver_id, cargo_weight_kg, origin, destination, cargo_id } = req.body;

      const [vehicles] = await pool.query('SELECT id, max_load_capacity_kg, status FROM vehicles WHERE id = ?', [vehicle_id]);
      if (!vehicles.length) return res.status(404).json({ error: 'Vehicle not found.' });
      if (vehicles[0].status !== 'available') {
        return res.status(400).json({ error: 'Vehicle is not available (on trip or in shop).' });
      }
      if (Number(cargo_weight_kg) > Number(vehicles[0].max_load_capacity_kg)) {
        return res.status(400).json({ error: `Cargo weight (${cargo_weight_kg} kg) exceeds vehicle max capacity (${vehicles[0].max_load_capacity_kg} kg).` });
      }

      const [drivers] = await pool.query(
        'SELECT id, status, license_expiry FROM drivers WHERE id = ?',
        [driver_id]
      );
      if (!drivers.length) return res.status(404).json({ error: 'Driver not found.' });
      if (drivers[0].status === 'suspended') {
        return res.status(400).json({ error: 'Driver is suspended.' });
      }
      if (new Date(drivers[0].license_expiry) < new Date()) {
        return res.status(400).json({ error: 'Driver license has expired.' });
      }
      if (drivers[0].status === 'on_trip') {
        return res.status(400).json({ error: 'Driver is already on a trip.' });
      }

      const [result] = await pool.query(
        `INSERT INTO trips (vehicle_id, driver_id, cargo_id, cargo_weight_kg, origin, destination, status, created_by)
         VALUES (?, ?, ?, ?, ?, ?, 'draft', ?)`,
        [vehicle_id, driver_id, cargo_id || null, cargo_weight_kg, origin || null, destination || null, req.user.id]
      );
      const [row] = await pool.query(`
        SELECT t.*, v.name AS vehicle_name, v.license_plate, d.full_name AS driver_name
        FROM trips t JOIN vehicles v ON t.vehicle_id = v.id JOIN drivers d ON t.driver_id = d.id
        WHERE t.id = ?
      `, [result.insertId]);
      res.status(201).json(row[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

router.patch(
  '/:id',
  requireRole('dispatcher', 'manager'),
  [
    param('id').isInt(),
    body('status').isIn(['draft', 'dispatched', 'in_progress', 'completed', 'cancelled']),
    body('odometer_start').optional().isFloat({ min: 0 }),
    body('odometer_end').optional().isFloat({ min: 0 }),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const [trips] = await pool.query('SELECT * FROM trips WHERE id = ?', [req.params.id]);
      if (!trips.length) return res.status(404).json({ error: 'Trip not found.' });
      const trip = trips[0];
      const newStatus = req.body.status;

      if (newStatus === 'dispatched') {
        await pool.query('UPDATE vehicles SET status = ? WHERE id = ?', ['on_trip', trip.vehicle_id]);
        await pool.query('UPDATE drivers SET status = ? WHERE id = ?', ['on_trip', trip.driver_id]);
        await pool.query('UPDATE trips SET status = ?, dispatched_at = NOW(), odometer_start = COALESCE(?, odometer_start) WHERE id = ?',
          [newStatus, req.body.odometer_start || null, req.params.id]);
        if (trip.cargo_id) {
          await pool.query('UPDATE cargo SET status = ? WHERE id = ?', ['in_transit', trip.cargo_id]);
        }
      } else if (newStatus === 'completed') {
        await pool.query('UPDATE vehicles SET status = ?, odometer_km = COALESCE(?, odometer_km) WHERE id = ?',
          ['available', req.body.odometer_end || null, trip.vehicle_id]);
        await pool.query('UPDATE drivers SET status = ? WHERE id = ?', ['off_duty', trip.driver_id]);
        await pool.query('UPDATE trips SET status = ?, completed_at = NOW(), odometer_end = ? WHERE id = ?',
          [newStatus, req.body.odometer_end || null, req.params.id]);
        if (req.body.odometer_end != null) {
          await pool.query('UPDATE vehicles SET odometer_km = ? WHERE id = ?', [req.body.odometer_end, trip.vehicle_id]);
        }
        if (trip.cargo_id) {
          await pool.query('UPDATE cargo SET status = ? WHERE id = ?', ['delivered', trip.cargo_id]);
        }
      } else if (newStatus === 'cancelled') {
        if (trip.status === 'dispatched' || trip.status === 'in_progress') {
          await pool.query('UPDATE vehicles SET status = ? WHERE id = ?', ['available', trip.vehicle_id]);
          await pool.query('UPDATE drivers SET status = ? WHERE id = ?', ['off_duty', trip.driver_id]);
          if (trip.cargo_id) await pool.query('UPDATE cargo SET status = ? WHERE id = ?', ['pending', trip.cargo_id]);
        }
        await pool.query('UPDATE trips SET status = ? WHERE id = ?', [newStatus, req.params.id]);
      } else {
        await pool.query('UPDATE trips SET status = ?, odometer_start = COALESCE(?, odometer_start), odometer_end = ? WHERE id = ?',
          [newStatus, req.body.odometer_start || null, req.body.odometer_end || null, req.params.id]);
      }

      const [updated] = await pool.query(`
        SELECT t.*, v.name AS vehicle_name, v.license_plate, d.full_name AS driver_name
        FROM trips t JOIN vehicles v ON t.vehicle_id = v.id JOIN drivers d ON t.driver_id = d.id
        WHERE t.id = ?
      `, [req.params.id]);
      res.json(updated[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

module.exports = router;
