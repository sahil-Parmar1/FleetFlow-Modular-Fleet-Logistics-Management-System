const express = require('express');
const { pool } = require('../db/connection');
const { authenticate } = require('../middleware/auth');

const router = express.Router();

router.get('/kpis', authenticate, async (req, res) => {
  try {
    const [onTrip] = await pool.query(
      "SELECT COUNT(*) AS count FROM vehicles WHERE status = 'on_trip'"
    );
    const [inShop] = await pool.query(
      "SELECT COUNT(*) AS count FROM vehicles WHERE status = 'in_shop'"
    );
    const [total] = await pool.query(
      "SELECT COUNT(*) AS count FROM vehicles WHERE status != 'out_of_service'"
    );
    const [assigned] = await pool.query(
      "SELECT COUNT(*) AS count FROM vehicles WHERE status IN ('on_trip', 'in_shop')"
    );
    const [pendingCargo] = await pool.query(
      "SELECT COUNT(*) AS count FROM cargo WHERE status = 'pending'"
    );

    const totalFleet = total[0].count || 0;
    const utilizationRate = totalFleet > 0
      ? Math.round((assigned[0].count / totalFleet) * 100)
      : 0;

    res.json({
      activeFleet: onTrip[0].count || 0,
      maintenanceAlerts: inShop[0].count || 0,
      utilizationRate,
      pendingCargo: pendingCargo[0].count || 0,
      totalFleet,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/vehicles', authenticate, async (req, res) => {
  try {
    const { type, status, region } = req.query;
    let sql = `
      SELECT v.*, vt.name AS vehicle_type_name
      FROM vehicles v
      JOIN vehicle_types vt ON v.vehicle_type_id = vt.id
      WHERE v.status != 'out_of_service'
    `;
    const params = [];
    if (type) {
      sql += ' AND vt.name = ?';
      params.push(type);
    }
    if (status) {
      sql += ' AND v.status = ?';
      params.push(status);
    }
    sql += ' ORDER BY v.name';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/vehicle-types', authenticate, async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM vehicle_types ORDER BY name');
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
