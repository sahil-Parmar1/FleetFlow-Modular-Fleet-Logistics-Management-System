const express = require('express');
const { pool } = require('../db/connection');
const { authenticate, requireRole } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

router.get('/fuel-efficiency', requireRole('manager', 'financial_analyst'), async (req, res) => {
  try {
    const { vehicle_id } = req.query;
    let sql = `
      SELECT v.id AS vehicle_id, v.name, v.license_plate,
             SUM(f.liters) AS total_liters, SUM(f.total_cost) AS total_fuel_cost,
             MAX(f.odometer_km) - MIN(f.odometer_km) AS km_range
      FROM vehicles v
      LEFT JOIN fuel_logs f ON v.id = f.vehicle_id AND f.odometer_km IS NOT NULL
      WHERE v.status != 'out_of_service'
    `;
    const params = [];
    if (vehicle_id) { sql += ' AND v.id = ?'; params.push(vehicle_id); }
    sql += ' GROUP BY v.id, v.name, v.license_plate';
    const [rows] = await pool.query(sql, params);
    const withEfficiency = rows.map(r => ({
      ...r,
      km_per_liter: r.total_liters > 0 && r.km_range > 0 ? (r.km_range / r.total_liters).toFixed(2) : null,
    }));
    res.json(withEfficiency);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/vehicle-roi', requireRole('manager', 'financial_analyst'), async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT v.id, v.name, v.license_plate, v.acquisition_cost, v.acquired_at,
             (SELECT COALESCE(SUM(total_cost), 0) FROM fuel_logs WHERE vehicle_id = v.id) AS total_fuel,
             (SELECT COALESCE(SUM(cost), 0) FROM maintenance_logs WHERE vehicle_id = v.id) AS total_maintenance
      FROM vehicles v
      WHERE v.status != 'out_of_service' AND v.acquisition_cost > 0
    `);
    const withRoi = rows.map(r => {
      const totalCost = Number(r.total_fuel) + Number(r.total_maintenance);
      const roi = r.acquisition_cost > 0 ? ((0 - totalCost) / r.acquisition_cost * 100).toFixed(2) : null;
      return { ...r, total_operational_cost: totalCost, roi_percent: roi };
    });
    res.json(withRoi);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/operational-cost', authenticate, async (req, res) => {
  try {
    const { vehicle_id } = req.query;
    let sql = `
      SELECT v.id, v.name, v.license_plate,
             (SELECT COALESCE(SUM(total_cost), 0) FROM fuel_logs WHERE vehicle_id = v.id) AS fuel_total,
             (SELECT COALESCE(SUM(cost), 0) FROM maintenance_logs WHERE vehicle_id = v.id) AS maintenance_total
      FROM vehicles v
      WHERE v.status != 'out_of_service'
    `;
    const params = [];
    if (vehicle_id) { sql += ' AND v.id = ?'; params.push(vehicle_id); }
    const [rows] = await pool.query(sql, params);
    const withTotal = rows.map(r => ({
      ...r,
      total_operational_cost: Number(r.fuel_total) + Number(r.maintenance_total),
    }));
    res.json(withTotal);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/export/csv', requireRole('manager', 'financial_analyst'), async (req, res) => {
  try {
    const { type } = req.query;
    if (type === 'trips') {
      const [rows] = await pool.query(`
        SELECT t.id, t.origin, t.destination, t.status, t.cargo_weight_kg, t.dispatched_at, t.completed_at,
               v.name AS vehicle_name, v.license_plate, d.full_name AS driver_name
        FROM trips t
        JOIN vehicles v ON t.vehicle_id = v.id
        JOIN drivers d ON t.driver_id = d.id
        ORDER BY t.created_at DESC
      `);
      const header = Object.keys(rows[0] || {}).join(',');
      const lines = rows.map(r => Object.values(r).map(v => `"${v}"`).join(','));
      const csv = [header, ...lines].join('\n');
      res.setHeader('Content-Type', 'text/csv');
      res.setHeader('Content-Disposition', 'attachment; filename=trips-export.csv');
      return res.send(csv);
    }
    if (type === 'fuel') {
      const [rows] = await pool.query(`
        SELECT f.id, v.name AS vehicle_name, v.license_plate, f.liters, f.total_cost, f.fueled_at
        FROM fuel_logs f JOIN vehicles v ON f.vehicle_id = v.id ORDER BY f.fueled_at DESC
      `);
      const header = Object.keys(rows[0] || {}).join(',');
      const lines = rows.map(r => Object.values(r).map(v => `"${v}"`).join(','));
      const csv = [header, ...lines].join('\n');
      res.setHeader('Content-Type', 'text/csv');
      res.setHeader('Content-Disposition', 'attachment; filename=fuel-export.csv');
      return res.send(csv);
    }
    res.status(400).json({ error: 'Invalid export type. Use type=trips or type=fuel' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
