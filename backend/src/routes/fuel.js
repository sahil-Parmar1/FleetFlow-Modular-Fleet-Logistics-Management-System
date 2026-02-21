const express = require('express');
const { body, param, validationResult } = require('express-validator');
const { pool } = require('../db/connection');
const { authenticate, requireRole } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

router.get('/', async (req, res) => {
  try {
    const { vehicle_id } = req.query;
    let sql = `
      SELECT f.*, v.name AS vehicle_name, v.license_plate
      FROM fuel_logs f
      JOIN vehicles v ON f.vehicle_id = v.id
      WHERE 1=1
    `;
    const params = [];
    if (vehicle_id) { sql += ' AND f.vehicle_id = ?'; params.push(vehicle_id); }
    sql += ' ORDER BY f.fueled_at DESC';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post(
  '/',
  requireRole('manager', 'dispatcher', 'financial_analyst'),
  [
    body('vehicle_id').isInt(),
    body('liters').isFloat({ min: 0 }),
    body('total_cost').isFloat({ min: 0 }),
    body('cost_per_liter').optional().isFloat({ min: 0 }),
    body('odometer_km').optional().isFloat({ min: 0 }),
    body('trip_id').optional().isInt(),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const { vehicle_id, liters, total_cost, cost_per_liter, odometer_km, trip_id } = req.body;
      const [result] = await pool.query(
        `INSERT INTO fuel_logs (vehicle_id, trip_id, liters, cost_per_liter, total_cost, odometer_km) VALUES (?, ?, ?, ?, ?, ?)`,
        [vehicle_id, trip_id || null, liters, cost_per_liter || null, total_cost, odometer_km || null]
      );
      const [row] = await pool.query(`
        SELECT f.*, v.name AS vehicle_name, v.license_plate FROM fuel_logs f
        JOIN vehicles v ON f.vehicle_id = v.id WHERE f.id = ?
      `, [result.insertId]);
      res.status(201).json(row[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

module.exports = router;
