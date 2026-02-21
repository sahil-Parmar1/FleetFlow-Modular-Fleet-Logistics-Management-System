-- FleetFlow Database Schema
-- Run this after creating database: CREATE DATABASE fleetflow;

-- Roles for RBAC
CREATE TABLE IF NOT EXISTS roles (
  id INT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(50) UNIQUE NOT NULL,
  description VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Users (Fleet Managers, Dispatchers, Safety Officers, Financial Analysts)
CREATE TABLE IF NOT EXISTS users (
  id INT PRIMARY KEY AUTO_INCREMENT,
  email VARCHAR(255) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(255) NOT NULL,
  role_id INT NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  reset_token VARCHAR(255) NULL,
  reset_token_expires TIMESTAMP NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (role_id) REFERENCES roles(id)
);

-- Password reset tokens (optional separate table for cleaner expiry)
-- Handled via users.reset_token above

-- Vehicle types
CREATE TABLE IF NOT EXISTS vehicle_types (
  id INT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(50) UNIQUE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Vehicles (Asset Registry)
CREATE TABLE IF NOT EXISTS vehicles (
  id INT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(255) NOT NULL,
  model VARCHAR(255),
  license_plate VARCHAR(50) UNIQUE NOT NULL,
  vehicle_type_id INT NOT NULL,
  max_load_capacity_kg DECIMAL(12,2) NOT NULL,
  odometer_km DECIMAL(12,2) DEFAULT 0,
  status ENUM('available', 'on_trip', 'in_shop', 'out_of_service') DEFAULT 'available',
  acquisition_cost DECIMAL(14,2) NULL,
  acquired_at DATE NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (vehicle_type_id) REFERENCES vehicle_types(id)
);

-- Driver license categories (e.g. Van, Truck, Bike)
CREATE TABLE IF NOT EXISTS license_categories (
  id INT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(50) UNIQUE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Drivers
CREATE TABLE IF NOT EXISTS drivers (
  id INT PRIMARY KEY AUTO_INCREMENT,
  full_name VARCHAR(255) NOT NULL,
  email VARCHAR(255),
  phone VARCHAR(50),
  license_number VARCHAR(100) NOT NULL,
  license_category_id INT NOT NULL,
  license_expiry DATE NOT NULL,
  status ENUM('on_duty', 'off_duty', 'on_trip', 'suspended') DEFAULT 'off_duty',
  safety_score DECIMAL(5,2) DEFAULT 100.00,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (license_category_id) REFERENCES license_categories(id)
);

-- Cargo / Shipments (pending for assignment)
CREATE TABLE IF NOT EXISTS cargo (
  id INT PRIMARY KEY AUTO_INCREMENT,
  description VARCHAR(500),
  weight_kg DECIMAL(12,2) NOT NULL,
  origin VARCHAR(255),
  destination VARCHAR(255),
  status ENUM('pending', 'assigned', 'in_transit', 'delivered', 'cancelled') DEFAULT 'pending',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Trips (Dispatcher workflow)
CREATE TABLE IF NOT EXISTS trips (
  id INT PRIMARY KEY AUTO_INCREMENT,
  vehicle_id INT NOT NULL,
  driver_id INT NOT NULL,
  cargo_id INT NULL,
  cargo_weight_kg DECIMAL(12,2) NOT NULL,
  origin VARCHAR(255),
  destination VARCHAR(255),
  status ENUM('draft', 'dispatched', 'in_progress', 'completed', 'cancelled') DEFAULT 'draft',
  odometer_start DECIMAL(12,2) NULL,
  odometer_end DECIMAL(12,2) NULL,
  dispatched_at TIMESTAMP NULL,
  completed_at TIMESTAMP NULL,
  created_by INT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (vehicle_id) REFERENCES vehicles(id),
  FOREIGN KEY (driver_id) REFERENCES drivers(id),
  FOREIGN KEY (cargo_id) REFERENCES cargo(id),
  FOREIGN KEY (created_by) REFERENCES users(id)
);

-- Maintenance / Service logs
CREATE TABLE IF NOT EXISTS maintenance_logs (
  id INT PRIMARY KEY AUTO_INCREMENT,
  vehicle_id INT NOT NULL,
  type ENUM('preventative', 'reactive', 'inspection') DEFAULT 'reactive',
  description VARCHAR(500),
  cost DECIMAL(12,2) DEFAULT 0,
  performed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  completed_at TIMESTAMP NULL,
  status ENUM('scheduled', 'in_progress', 'completed') DEFAULT 'scheduled',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (vehicle_id) REFERENCES vehicles(id)
);

-- Fuel logs (per vehicle, can link to trip optionally)
CREATE TABLE IF NOT EXISTS fuel_logs (
  id INT PRIMARY KEY AUTO_INCREMENT,
  vehicle_id INT NOT NULL,
  trip_id INT NULL,
  liters DECIMAL(10,2) NOT NULL,
  cost_per_liter DECIMAL(10,2),
  total_cost DECIMAL(12,2) NOT NULL,
  odometer_km DECIMAL(12,2) NULL,
  fueled_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (vehicle_id) REFERENCES vehicles(id),
  FOREIGN KEY (trip_id) REFERENCES trips(id)
);

-- Other expenses (optional, for total operational cost)
CREATE TABLE IF NOT EXISTS expenses (
  id INT PRIMARY KEY AUTO_INCREMENT,
  vehicle_id INT NOT NULL,
  trip_id INT NULL,
  type VARCHAR(100),
  amount DECIMAL(12,2) NOT NULL,
  description VARCHAR(500),
  expense_date DATE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (vehicle_id) REFERENCES vehicles(id),
  FOREIGN KEY (trip_id) REFERENCES trips(id)
);

-- Indexes for common queries
CREATE INDEX idx_vehicles_status ON vehicles(status);
CREATE INDEX idx_vehicles_type ON vehicles(vehicle_type_id);
CREATE INDEX idx_drivers_status ON drivers(status);
CREATE INDEX idx_drivers_license_expiry ON drivers(license_expiry);
CREATE INDEX idx_trips_status ON trips(status);
CREATE INDEX idx_trips_vehicle ON trips(vehicle_id);
CREATE INDEX idx_trips_driver ON trips(driver_id);
CREATE INDEX idx_maintenance_vehicle ON maintenance_logs(vehicle_id);
CREATE INDEX idx_fuel_vehicle ON fuel_logs(vehicle_id);
CREATE INDEX idx_cargo_status ON cargo(status);
