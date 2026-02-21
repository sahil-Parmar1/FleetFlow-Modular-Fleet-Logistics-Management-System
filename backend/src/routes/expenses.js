const express = require('express');
const { body, validationResult } = require('express-validator');
const { pool } = require('../db/connection');
const { authenticate, requireRole } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

router.get('/', async (req, res) => {
  try {
    const { vehicle_id } = req.query;
    let sql = `
      SELECT e.*, v.name AS vehicle_name, v.license_plate
      FROM expenses e
      JOIN vehicles v ON e.vehicle_id = v.id
      WHERE 1=1
    `;
    const params = [];
    if (vehicle_id) { sql += ' AND e.vehicle_id = ?'; params.push(vehicle_id); }
    sql += ' ORDER BY e.expense_date DESC, e.created_at DESC';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post(
  '/',
  requireRole('manager', 'financial_analyst', 'dispatcher'),
  [
    body('vehicle_id').isInt(),
    body('amount').isFloat({ min: 0 }),
    body('type').optional().trim(),
    body('description').optional().trim(),
    body('expense_date').optional().isISO8601(),
    body('trip_id').optional().isInt(),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const { vehicle_id, amount, type, description, expense_date, trip_id } = req.body;
      const [result] = await pool.query(
        `INSERT INTO expenses (vehicle_id, trip_id, type, amount, description, expense_date) VALUES (?, ?, ?, ?, ?, ?)`,
        [vehicle_id, trip_id || null, type || null, amount, description || null, expense_date || new Date().toISOString().slice(0, 10)]
      );
      const [row] = await pool.query(`
        SELECT e.*, v.name AS vehicle_name, v.license_plate FROM expenses e
        JOIN vehicles v ON e.vehicle_id = v.id WHERE e.id = ?
      `, [result.insertId]);
      res.status(201).json(row[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

module.exports = router;
