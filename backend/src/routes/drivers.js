const express = require('express');
const { body, param, validationResult } = require('express-validator');
const { pool } = require('../db/connection');
const { authenticate, requireRole } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

router.get('/', async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT d.*, lc.name AS license_category_name,
             (d.license_expiry >= CURDATE()) AS license_valid
      FROM drivers d
      JOIN license_categories lc ON d.license_category_id = lc.id
      ORDER BY d.full_name
    `);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/available', async (req, res) => {
  try {
    const { license_category } = req.query;
    let sql = `
      SELECT d.*, lc.name AS license_category_name
      FROM drivers d
      JOIN license_categories lc ON d.license_category_id = lc.id
      WHERE d.status IN ('on_duty', 'off_duty') AND d.license_expiry >= CURDATE() AND d.status != 'suspended'
    `;
    const params = [];
    if (license_category) {
      sql += ' AND lc.name = ?';
      params.push(license_category);
    }
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/:id', param('id').isInt(), async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT d.*, lc.name AS license_category_name
      FROM drivers d
      JOIN license_categories lc ON d.license_category_id = lc.id
      WHERE d.id = ?
    `, [req.params.id]);
    if (!rows.length) return res.status(404).json({ error: 'Driver not found.' });
    res.json(rows[0]);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post(
  '/',
  requireRole('manager', 'safety_officer'),
  [
    body('full_name').trim().notEmpty(),
    body('license_number').trim().notEmpty(),
    body('license_category_id').isInt(),
    body('license_expiry').isISO8601(),
    body('email').optional().isEmail(),
    body('phone').optional().trim(),
    body('safety_score').optional().isFloat({ min: 0, max: 100 }),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const { full_name, email, phone, license_number, license_category_id, license_expiry, safety_score = 100 } = req.body;
      const [result] = await pool.query(
        `INSERT INTO drivers (full_name, email, phone, license_number, license_category_id, license_expiry, safety_score, status)
         VALUES (?, ?, ?, ?, ?, ?, ?, 'off_duty')`,
        [full_name, email || null, phone || null, license_number, license_category_id, license_expiry, safety_score]
      );
      const [newRow] = await pool.query(`
        SELECT d.*, lc.name AS license_category_name FROM drivers d
        JOIN license_categories lc ON d.license_category_id = lc.id WHERE d.id = ?
      `, [result.insertId]);
      res.status(201).json(newRow[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

router.patch(
  '/:id',
  requireRole('manager', 'safety_officer'),
  [
    param('id').isInt(),
    body('full_name').optional().trim().notEmpty(),
    body('email').optional().isEmail(),
    body('phone').optional().trim(),
    body('license_number').optional().trim().notEmpty(),
    body('license_category_id').optional().isInt(),
    body('license_expiry').optional().isISO8601(),
    body('status').optional().isIn(['on_duty', 'off_duty', 'on_trip', 'suspended']),
    body('safety_score').optional().isFloat({ min: 0, max: 100 }),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const allowed = ['full_name', 'email', 'phone', 'license_number', 'license_category_id', 'license_expiry', 'status', 'safety_score'];
      const updates = {};
      allowed.forEach(k => { if (req.body[k] !== undefined) updates[k] = req.body[k]; });
      if (Object.keys(updates).length === 0) return res.status(400).json({ error: 'No fields to update.' });

      const setClause = Object.keys(updates).map(k => `${k} = ?`).join(', ');
      const values = [...Object.values(updates), req.params.id];
      await pool.query(`UPDATE drivers SET ${setClause} WHERE id = ?`, values);

      const [rows] = await pool.query(`
        SELECT d.*, lc.name AS license_category_name FROM drivers d
        JOIN license_categories lc ON d.license_category_id = lc.id WHERE d.id = ?
      `, [req.params.id]);
      if (!rows.length) return res.status(404).json({ error: 'Driver not found.' });
      res.json(rows[0]);
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

module.exports = router;
