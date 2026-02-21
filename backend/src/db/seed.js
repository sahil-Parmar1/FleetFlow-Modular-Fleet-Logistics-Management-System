require('dotenv').config();
const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');

async function seed() {
  const { pool } = require('./connection');

  try {
    const [roles] = await pool.query('SELECT id FROM roles WHERE name = ?', ['manager']);
    if (roles.length > 0) {
      console.log('Seed already applied.');
      process.exit(0);
    }

    await pool.query(
      `INSERT INTO roles (name, description) VALUES 
       ('manager', 'Fleet Manager - vehicle health, lifecycle, scheduling'),
       ('dispatcher', 'Dispatcher - create trips, assign drivers'),
       ('safety_officer', 'Safety Officer - compliance, license, safety scores'),
       ('financial_analyst', 'Financial Analyst - fuel, maintenance ROI, costs')`
    );

    const [managerRole] = await pool.query('SELECT id FROM roles WHERE name = ?', ['manager']);
    const hash = await bcrypt.hash('Admin123!', 10);
    await pool.query(
      `INSERT INTO users (email, password_hash, full_name, role_id) VALUES (?, ?, ?, ?)`,
      ['admin@fleetflow.com', hash, 'Admin User', managerRole[0].id]
    );

    await pool.query(
      `INSERT INTO vehicle_types (name) VALUES ('Truck'), ('Van'), ('Bike')`
    );

    const [vanType] = await pool.query('SELECT id FROM vehicle_types WHERE name = ?', ['Van']);
    await pool.query(
      `INSERT INTO vehicles (name, model, license_plate, vehicle_type_id, max_load_capacity_kg, status) 
       VALUES ('Van-01', 'Ford Transit', 'ABC-1234', ?, 500, 'available')`,
      [vanType[0].id]
    );

    const [vanCategory] = await pool.query('SELECT id FROM license_categories WHERE name = ?', ['Van']);
    if (!vanCategory.length) {
      await pool.query(`INSERT INTO license_categories (name) VALUES ('Van'), ('Truck'), ('Bike')`);
    }
    const [cat] = await pool.query('SELECT id FROM license_categories WHERE name = ?', ['Van']);
    const expiry = new Date();
    expiry.setFullYear(expiry.getFullYear() + 1);
    await pool.query(
      `INSERT INTO drivers (full_name, email, license_number, license_category_id, license_expiry, status) 
       VALUES ('Alex Driver', 'alex@example.com', 'LIC-001', ?, ?, 'off_duty')`,
      [cat[0].id, expiry.toISOString().slice(0, 10)]
    );

    console.log('Seed completed. Login: admin@fleetflow.com / Admin123!');
  } catch (err) {
    console.error('Seed failed:', err.message);
    process.exit(1);
  } finally {
    await pool.end();
  }
}

seed();
