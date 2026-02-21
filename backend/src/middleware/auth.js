const jwt = require('jsonwebtoken');
const { pool } = require('../db/connection');

const JWT_SECRET = process.env.JWT_SECRET || 'dev-secret-change-in-production';

async function authenticate(req, res, next) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Access denied. No token provided.' });
  }
  const token = authHeader.slice(7);
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const [users] = await pool.query(
      'SELECT id, email, full_name, role_id, is_active FROM users WHERE id = ?',
      [decoded.userId]
    );
    if (!users.length || !users[0].is_active) {
      return res.status(401).json({ error: 'Invalid or inactive user.' });
    }
    const [roles] = await pool.query('SELECT name FROM roles WHERE id = ?', [users[0].role_id]);
    req.user = { ...users[0], role: roles[0]?.name };
    next();
  } catch (err) {
    return res.status(401).json({ error: 'Invalid or expired token.' });
  }
}

function requireRole(...allowedRoles) {
  return (req, res, next) => {
    if (!req.user) return res.status(401).json({ error: 'Not authenticated.' });
    if (!allowedRoles.includes(req.user.role)) {
      return res.status(403).json({ error: 'Insufficient permissions.' });
    }
    next();
  };
}

module.exports = { authenticate, requireRole, JWT_SECRET };
