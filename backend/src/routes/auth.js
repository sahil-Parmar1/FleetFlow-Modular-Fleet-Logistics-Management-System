const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { body, validationResult } = require('express-validator');
const { pool } = require('../db/connection');
const { authenticate, JWT_SECRET } = require('../middleware/auth');

const router = express.Router();

// List roles for registration (public)
router.get('/roles', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT id, name, description FROM roles ORDER BY name');
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post(
  '/register',
  [
    body('email').isEmail().normalizeEmail(),
    body('password').isLength({ min: 6 }).withMessage('Password must be at least 6 characters'),
    body('full_name').trim().notEmpty().withMessage('Full name is required'),
    body('role_id').isInt().withMessage('Role is required'),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const { email, password, full_name, role_id } = req.body;

      const [existing] = await pool.query('SELECT id FROM users WHERE email = ?', [email]);
      if (existing.length) return res.status(400).json({ error: 'An account with this email already exists.' });

      const [roles] = await pool.query('SELECT id, name FROM roles WHERE id = ?', [role_id]);
      if (!roles.length) return res.status(400).json({ error: 'Invalid role.' });

      const password_hash = await bcrypt.hash(password, 10);
      const [result] = await pool.query(
        'INSERT INTO users (email, password_hash, full_name, role_id, is_active) VALUES (?, ?, ?, ?, 1)',
        [email, password_hash, full_name, role_id]
      );

      const userId = result.insertId;
      const token = jwt.sign(
        { userId },
        JWT_SECRET,
        { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
      );

      res.status(201).json({
        token,
        user: {
          id: userId,
          email,
          fullName: full_name,
          role: roles[0].name,
        },
      });
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

router.post(
  '/login',
  [
    body('email').isEmail().normalizeEmail(),
    body('password').notEmpty(),
  ],
  async (req, res) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

      const { email, password } = req.body;
      const [users] = await pool.query(
        'SELECT u.id, u.email, u.password_hash, u.full_name, u.role_id, r.name AS role_name FROM users u JOIN roles r ON u.role_id = r.id WHERE u.email = ? AND u.is_active = 1',
        [email]
      );
      if (!users.length) return res.status(401).json({ error: 'Invalid email or password.' });

      const valid = await bcrypt.compare(password, users[0].password_hash);
      if (!valid) return res.status(401).json({ error: 'Invalid email or password.' });

      const token = jwt.sign(
        { userId: users[0].id },
        JWT_SECRET,
        { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
      );
      res.json({
        token,
        user: {
          id: users[0].id,
          email: users[0].email,
          fullName: users[0].full_name,
          role: users[0].role_name,
        },
      });
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  }
);

router.post('/forgot-password', [body('email').isEmail().normalizeEmail()], async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

    const [users] = await pool.query('SELECT id FROM users WHERE email = ?', [req.body.email]);
    if (!users.length) {
      return res.json({ message: 'If that email exists, we sent a reset link.' });
    }
    const crypto = require('crypto');
    const token = crypto.randomBytes(32).toString('hex');
    const expires = new Date(Date.now() + 60 * 60 * 1000);
    await pool.query(
      'UPDATE users SET reset_token = ?, reset_token_expires = ? WHERE id = ?',
      [token, expires, users[0].id]
    );
    // In production: send email with link containing token
    res.json({ message: 'If that email exists, we sent a reset link.', resetToken: token });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/me', authenticate, (req, res) => {
  res.json({
    id: req.user.id,
    email: req.user.email,
    fullName: req.user.full_name,
    role: req.user.role,
  });
});

module.exports = router;
