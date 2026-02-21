const express = require('express');
const { body, param, validationResult } = require('express-validator');
const { pool } = require('../db/connection');
const { authenticate, requireRole } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

router.get('/', async (req, res) => {
  try {
    const { status } = req.query;
    let sql = 'SELECT * FROM cargo WHERE 1=1';
    const params = [];
    if (status) {
      sql += ' AND status = ?';
      params.push(status);
    }
    sql += ' ORDER BY created_at DESC';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post(
  '/',
  requireRole('dispatcher', 'manager'),
  [
    body('description').optional().trim(),
    body('weight_kg').isFloat({ min: 0 }),
    body('origin').optional().trim(),
    body('destination').optional().trim(),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });
      const [result] = await pool.query(
        'INSERT INTO cargo (description, weight_kg, origin, destination, status) VALUES (?, ?, ?, ?, ?)',
        [req.body.description || null, req.body.weight_kg, req.body.origin || null, req.body.destination || null, 'pending']
      );
      const [row] = await pool.query('SELECT * FROM cargo WHERE id = ?', [result.insertId]);
      res.status(201).json(row[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

router.patch('/:id', requireRole('dispatcher', 'manager'), param('id').isInt(), async (req, res) => {
  try {
    const allowed = ['description', 'weight_kg', 'origin', 'destination', 'status'];
    const updates = {};
    allowed.forEach(k => { if (req.body[k] !== undefined) updates[k] = req.body[k]; });
    if (Object.keys(updates).length === 0) return res.status(400).json({ error: 'No fields to update.' });
    const setClause = Object.keys(updates).map(k => `${k} = ?`).join(', ');
    await pool.query(`UPDATE cargo SET ${setClause} WHERE id = ?`, [...Object.values(updates), req.params.id]);
    const [rows] = await pool.query('SELECT * FROM cargo WHERE id = ?', [req.params.id]);
    if (!rows.length) return res.status(404).json({ error: 'Cargo not found.' });
    res.json(rows[0]);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
