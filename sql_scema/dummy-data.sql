-- =============================================================================
-- FleetFlow - Complete Dummy Data
-- =============================================================================
-- Run the schema first: npm run db:migrate
-- Then load this data:
--   Option A: node src/db/load-dummy-data.js   (from backend folder)
--   Option B: Replace {{PASSWORD_HASH}} below, then run in MySQL:
--             mysql -u root -p fleetflow < src/db/dummy-data.sql
--
-- All user accounts use password: Password123!
-- =============================================================================

USE fleetflow;

-- -----------------------------------------------------------------------------
-- 1. ROLES
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO roles (name, description) VALUES
('manager', 'Fleet Manager - vehicle health, lifecycle, scheduling'),
('dispatcher', 'Dispatcher - create trips, assign drivers'),
('safety_officer', 'Safety Officer - compliance, license, safety scores'),
('financial_analyst', 'Financial Analyst - fuel, maintenance ROI, costs');

-- -----------------------------------------------------------------------------
-- 2. USERS (password for all: Password123!)
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO users (email, password_hash, full_name, role_id, is_active)
SELECT 'admin@fleetflow.com', '{{PASSWORD_HASH}}', 'Admin User', id, 1 FROM roles WHERE name = 'manager' LIMIT 1;
INSERT IGNORE INTO users (email, password_hash, full_name, role_id, is_active)
SELECT 'dispatcher@fleetflow.com', '{{PASSWORD_HASH}}', 'Jane Dispatcher', id, 1 FROM roles WHERE name = 'dispatcher' LIMIT 1;
INSERT IGNORE INTO users (email, password_hash, full_name, role_id, is_active)
SELECT 'safety@fleetflow.com', '{{PASSWORD_HASH}}', 'Mike Safety', id, 1 FROM roles WHERE name = 'safety_officer' LIMIT 1;
INSERT IGNORE INTO users (email, password_hash, full_name, role_id, is_active)
SELECT 'finance@fleetflow.com', '{{PASSWORD_HASH}}', 'Sarah Finance', id, 1 FROM roles WHERE name = 'financial_analyst' LIMIT 1;

-- -----------------------------------------------------------------------------
-- 3. VEHICLE TYPES
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO vehicle_types (name) VALUES ('Truck'), ('Van'), ('Bike');

-- -----------------------------------------------------------------------------
-- 4. LICENSE CATEGORIES
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO license_categories (name) VALUES ('Van'), ('Truck'), ('Bike');

-- -----------------------------------------------------------------------------
-- 5. VEHICLES
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO vehicles (name, model, license_plate, vehicle_type_id, max_load_capacity_kg, odometer_km, status, acquisition_cost, acquired_at)
SELECT 'Van-01', 'Ford Transit', 'ABC-1234', id, 500, 45200, 'available', 28000, DATE_SUB(CURDATE(), INTERVAL 1 YEAR) FROM vehicle_types WHERE name = 'Van' LIMIT 1;
INSERT IGNORE INTO vehicles (name, model, license_plate, vehicle_type_id, max_load_capacity_kg, odometer_km, status, acquisition_cost, acquired_at)
SELECT 'Van-02', 'Mercedes Sprinter', 'XYZ-5678', id, 750, 32100, 'available', 35000, DATE_SUB(CURDATE(), INTERVAL 1 YEAR) FROM vehicle_types WHERE name = 'Van' LIMIT 1;
INSERT IGNORE INTO vehicles (name, model, license_plate, vehicle_type_id, max_load_capacity_kg, odometer_km, status, acquisition_cost, acquired_at)
SELECT 'Truck-01', 'Isuzu NPR', 'TRK-9001', id, 3500, 125000, 'on_trip', 45000, DATE_SUB(CURDATE(), INTERVAL 1 YEAR) FROM vehicle_types WHERE name = 'Truck' LIMIT 1;
INSERT IGNORE INTO vehicles (name, model, license_plate, vehicle_type_id, max_load_capacity_kg, odometer_km, status, acquisition_cost, acquired_at)
SELECT 'Truck-02', 'Hino 500', 'TRK-9002', id, 4000, 89000, 'available', 52000, DATE_SUB(CURDATE(), INTERVAL 1 YEAR) FROM vehicle_types WHERE name = 'Truck' LIMIT 1;
INSERT IGNORE INTO vehicles (name, model, license_plate, vehicle_type_id, max_load_capacity_kg, odometer_km, status, acquisition_cost, acquired_at)
SELECT 'Van-03', 'Ford Transit', 'VAN-3300', id, 500, 21000, 'in_shop', 26000, DATE_SUB(CURDATE(), INTERVAL 1 YEAR) FROM vehicle_types WHERE name = 'Van' LIMIT 1;
INSERT IGNORE INTO vehicles (name, model, license_plate, vehicle_type_id, max_load_capacity_kg, odometer_km, status, acquisition_cost, acquired_at)
SELECT 'Bike-01', 'Honda PCX', 'BIK-1001', id, 50, 12000, 'available', 2800, DATE_SUB(CURDATE(), INTERVAL 1 YEAR) FROM vehicle_types WHERE name = 'Bike' LIMIT 1;

-- -----------------------------------------------------------------------------
-- 6. DRIVERS
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO drivers (full_name, email, phone, license_number, license_category_id, license_expiry, status, safety_score)
SELECT 'Alex Driver', 'alex@example.com', '+1-555-0101', 'LIC-001', id, DATE_ADD(CURDATE(), INTERVAL 1 YEAR), 'off_duty', 98.5 FROM license_categories WHERE name = 'Van' LIMIT 1;
INSERT IGNORE INTO drivers (full_name, email, phone, license_number, license_category_id, license_expiry, status, safety_score)
SELECT 'Maria Garcia', 'maria@example.com', '+1-555-0102', 'LIC-002', id, DATE_ADD(CURDATE(), INTERVAL 1 YEAR), 'on_trip', 95.0 FROM license_categories WHERE name = 'Truck' LIMIT 1;
INSERT IGNORE INTO drivers (full_name, email, phone, license_number, license_category_id, license_expiry, status, safety_score)
SELECT 'James Wilson', 'james@example.com', '+1-555-0103', 'LIC-003', id, DATE_ADD(CURDATE(), INTERVAL 1 YEAR), 'off_duty', 92.0 FROM license_categories WHERE name = 'Truck' LIMIT 1;
INSERT IGNORE INTO drivers (full_name, email, phone, license_number, license_category_id, license_expiry, status, safety_score)
SELECT 'Priya Singh', 'priya@example.com', '+1-555-0104', 'LIC-004', id, DATE_ADD(CURDATE(), INTERVAL 1 YEAR), 'off_duty', 100.0 FROM license_categories WHERE name = 'Van' LIMIT 1;
INSERT IGNORE INTO drivers (full_name, email, phone, license_number, license_category_id, license_expiry, status, safety_score)
SELECT 'Tom Chen', 'tom@example.com', '+1-555-0105', 'LIC-005', id, DATE_SUB(CURDATE(), INTERVAL 2 MONTH), 'suspended', 72.0 FROM license_categories WHERE name = 'Van' LIMIT 1;
INSERT IGNORE INTO drivers (full_name, email, phone, license_number, license_category_id, license_expiry, status, safety_score)
SELECT 'Emma Brown', 'emma@example.com', '+1-555-0106', 'LIC-006', id, DATE_ADD(CURDATE(), INTERVAL 1 YEAR), 'off_duty', 88.0 FROM license_categories WHERE name = 'Bike' LIMIT 1;

-- -----------------------------------------------------------------------------
-- 7. CARGO
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO cargo (description, weight_kg, origin, destination, status) VALUES
('Electronics shipment', 320, 'Warehouse A', 'Downtown Store', 'pending'),
('Office supplies', 180, 'Depot North', 'Business Park', 'pending'),
('Furniture - 2 pallets', 450, 'Warehouse B', 'Mall Branch', 'delivered'),
('Medical supplies', 95, 'Central Hub', 'Clinic East', 'pending'),
('Retail stock', 220, 'Distribution Center', 'Store 12', 'in_transit'),
('Cold chain - Pharma', 150, 'Cold Storage A', 'Hospital North', 'pending'),
('Building materials', 800, 'Lumber Yard', 'Site West', 'pending');

-- -----------------------------------------------------------------------------
-- 8. TRIPS
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO trips (vehicle_id, driver_id, cargo_id, cargo_weight_kg, origin, destination, status, odometer_start, odometer_end, dispatched_at, completed_at, created_by)
SELECT v.id, d.id, NULL, 400, 'Warehouse A', 'City Center', 'dispatched', 125000, NULL, NOW(), NULL, u.id
FROM vehicles v, drivers d, users u WHERE v.license_plate = 'TRK-9001' AND d.license_number = 'LIC-002' AND u.email = 'admin@fleetflow.com' LIMIT 1;
INSERT IGNORE INTO trips (vehicle_id, driver_id, cargo_id, cargo_weight_kg, origin, destination, status, odometer_start, odometer_end, dispatched_at, completed_at, created_by)
SELECT v.id, d.id, NULL, 250, 'Depot North', 'Industrial Zone', 'completed', 45200, 45380, DATE_SUB(NOW(), INTERVAL 1 DAY), DATE_SUB(NOW(), INTERVAL 1 DAY), u.id
FROM vehicles v, drivers d, users u WHERE v.license_plate = 'ABC-1234' AND d.license_number = 'LIC-001' AND u.email = 'admin@fleetflow.com' LIMIT 1;
INSERT IGNORE INTO trips (vehicle_id, driver_id, cargo_id, cargo_weight_kg, origin, destination, status, odometer_start, odometer_end, dispatched_at, completed_at, created_by)
SELECT v.id, d.id, NULL, 120, 'Hub East', 'Store 5', 'draft', NULL, NULL, NULL, NULL, u.id
FROM vehicles v, drivers d, users u WHERE v.license_plate = 'XYZ-5678' AND d.license_number = 'LIC-003' AND u.email = 'admin@fleetflow.com' LIMIT 1;
INSERT IGNORE INTO trips (vehicle_id, driver_id, cargo_id, cargo_weight_kg, origin, destination, status, odometer_start, odometer_end, dispatched_at, completed_at, created_by)
SELECT v.id, d.id, NULL, 350, 'Warehouse B', 'Port', 'cancelled', NULL, NULL, NULL, NULL, u.id
FROM vehicles v, drivers d, users u WHERE v.license_plate = 'TRK-9002' AND d.license_number = 'LIC-004' AND u.email = 'admin@fleetflow.com' LIMIT 1;

-- -----------------------------------------------------------------------------
-- 9. MAINTENANCE LOGS
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO maintenance_logs (vehicle_id, type, description, cost, status, completed_at)
SELECT id, 'reactive', 'Oil change and filter', 85.00, 'completed', NOW() FROM vehicles WHERE license_plate = 'VAN-3300' LIMIT 1;
INSERT IGNORE INTO maintenance_logs (vehicle_id, type, description, cost, status, completed_at)
SELECT id, 'preventative', 'Brake inspection', 120.00, 'in_progress', NULL FROM vehicles WHERE license_plate = 'VAN-3300' LIMIT 1;
INSERT IGNORE INTO maintenance_logs (vehicle_id, type, description, cost, status, completed_at)
SELECT id, 'inspection', 'Annual safety check', 0, 'scheduled', NULL FROM vehicles WHERE license_plate = 'TRK-9002' LIMIT 1;

-- -----------------------------------------------------------------------------
-- 10. FUEL LOGS
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO fuel_logs (vehicle_id, trip_id, liters, cost_per_liter, total_cost, odometer_km, fueled_at)
SELECT id, NULL, 45.5, 1.42, 64.61, 45200, DATE_SUB(NOW(), INTERVAL 1 DAY) FROM vehicles WHERE license_plate = 'ABC-1234' LIMIT 1;
INSERT IGNORE INTO fuel_logs (vehicle_id, trip_id, liters, cost_per_liter, total_cost, odometer_km, fueled_at)
SELECT id, NULL, 62.0, 1.38, 85.56, 125000, NOW() FROM vehicles WHERE license_plate = 'TRK-9001' LIMIT 1;
INSERT IGNORE INTO fuel_logs (vehicle_id, trip_id, liters, cost_per_liter, total_cost, odometer_km, fueled_at)
SELECT id, NULL, 38.0, 1.45, 55.10, 32100, DATE_SUB(NOW(), INTERVAL 3 DAY) FROM vehicles WHERE license_plate = 'XYZ-5678' LIMIT 1;
INSERT IGNORE INTO fuel_logs (vehicle_id, trip_id, liters, cost_per_liter, total_cost, odometer_km, fueled_at)
SELECT id, NULL, 120.0, 1.40, 168.00, 89000, DATE_SUB(NOW(), INTERVAL 2 DAY) FROM vehicles WHERE license_plate = 'TRK-9002' LIMIT 1;
INSERT IGNORE INTO fuel_logs (vehicle_id, trip_id, liters, cost_per_liter, total_cost, odometer_km, fueled_at)
SELECT id, NULL, 5.0, 1.45, 7.25, 12000, DATE_SUB(NOW(), INTERVAL 5 DAY) FROM vehicles WHERE license_plate = 'BIK-1001' LIMIT 1;

-- -----------------------------------------------------------------------------
-- 11. EXPENSES
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO expenses (vehicle_id, trip_id, type, amount, description, expense_date)
SELECT id, NULL, 'Toll', 24.50, 'Highway tolls', CURDATE() FROM vehicles WHERE license_plate = 'ABC-1234' LIMIT 1;
INSERT IGNORE INTO expenses (vehicle_id, trip_id, type, amount, description, expense_date)
SELECT id, NULL, 'Parking', 15.00, 'Delivery zone parking', DATE_SUB(CURDATE(), INTERVAL 1 DAY) FROM vehicles WHERE license_plate = 'TRK-9001' LIMIT 1;
INSERT IGNORE INTO expenses (vehicle_id, trip_id, type, amount, description, expense_date)
SELECT id, NULL, 'Permit', 50.00, 'City permit', DATE_SUB(CURDATE(), INTERVAL 7 DAY) FROM vehicles WHERE license_plate = 'XYZ-5678' LIMIT 1;

-- =============================================================================
-- End of dummy data. Login: admin@fleetflow.com / dispatcher@fleetflow.com / etc.
-- Password for all: Password123!
-- =============================================================================
