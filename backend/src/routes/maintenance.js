const express = require('express');
const { body, param, validationResult } = require('express-validator');
const { pool } = require('../db/connection');
const { authenticate, requireRole } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

router.get('/', async (req, res) => {
  try {
    const { vehicle_id, status } = req.query;
    let sql = `
      SELECT m.*, v.name AS vehicle_name, v.license_plate
      FROM maintenance_logs m
      JOIN vehicles v ON m.vehicle_id = v.id
      WHERE 1=1
    `;
    const params = [];
    if (vehicle_id) { sql += ' AND m.vehicle_id = ?'; params.push(vehicle_id); }
    if (status) { sql += ' AND m.status = ?'; params.push(status); }
    sql += ' ORDER BY m.performed_at DESC';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post(
  '/',
  requireRole('manager', 'dispatcher'),
  [
    body('vehicle_id').isInt(),
    body('type').isIn(['preventative', 'reactive', 'inspection']),
    body('description').optional().trim(),
    body('cost').optional().isFloat({ min: 0 }),
    body('status').optional().isIn(['scheduled', 'in_progress', 'completed']),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const { vehicle_id, type, description, cost = 0, status = 'scheduled' } = req.body;
      await pool.query('UPDATE vehicles SET status = ? WHERE id = ?', ['in_shop', vehicle_id]);

      const [result] = await pool.query(
        `INSERT INTO maintenance_logs (vehicle_id, type, description, cost, status) VALUES (?, ?, ?, ?, ?)`,
        [vehicle_id, type, description || null, cost, status]
      );
      const [row] = await pool.query(`
        SELECT m.*, v.name AS vehicle_name, v.license_plate FROM maintenance_logs m
        JOIN vehicles v ON m.vehicle_id = v.id WHERE m.id = ?
      `, [result.insertId]);
      res.status(201).json(row[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

router.patch(
  '/:id',
  requireRole('manager', 'dispatcher'),
  [
    param('id').isInt(),
    body('status').isIn(['scheduled', 'in_progress', 'completed']),
    body('cost').optional().isFloat({ min: 0 }),
    body('description').optional().trim(),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const [logs] = await pool.query('SELECT * FROM maintenance_logs WHERE id = ?', [req.params.id]);
      if (!logs.length) return res.status(404).json({ error: 'Maintenance log not found.' });
      const log = logs[0];

      const updates = { status: req.body.status };
      if (req.body.cost !== undefined) updates.cost = req.body.cost;
      if (req.body.description !== undefined) updates.description = req.body.description;
      if (req.body.status === 'completed') {
        updates.completed_at = new Date();
        const [otherActive] = await pool.query(
          'SELECT id FROM maintenance_logs WHERE vehicle_id = ? AND id != ? AND status IN (\'scheduled\', \'in_progress\')',
          [log.vehicle_id, req.params.id]
        );
        if (!otherActive.length) {
          await pool.query('UPDATE vehicles SET status = ? WHERE id = ?', ['available', log.vehicle_id]);
        }
      }
      const setClause = Object.keys(updates).map(k => `${k} = ?`).join(', ');
      await pool.query(`UPDATE maintenance_logs SET ${setClause} WHERE id = ?`, [...Object.values(updates), req.params.id]);

      const [row] = await pool.query(`
        SELECT m.*, v.name AS vehicle_name, v.license_plate FROM maintenance_logs m
        JOIN vehicles v ON m.vehicle_id = v.id WHERE m.id = ?
      `, [req.params.id]);
      res.json(row[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

module.exports = router;
