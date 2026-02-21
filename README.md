# FleetFlow – Modular Fleet & Logistics Management

Centralized, rule-based digital hub for delivery fleet lifecycle, driver safety, and financial performance.

## Stack

- **Frontend:** Flutter (cross-platform UI)
- **Backend:** Node.js + Express.js
- **Database:** MySQL

## Quick Start

### 1. Database

Create a MySQL database and user, then set env:

```bash
# MySQL
mysql -u root -p -e "CREATE DATABASE fleetflow;"
```

Copy `backend/.env.example` to `backend/.env` and set:

- `DB_HOST`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`
- `JWT_SECRET` (use a strong secret in production)

### 2. Backend

```bash
cd backend
npm install
npm run db:migrate   # applies schema
npm run db:seed      # roles + admin user + sample vehicle/driver
npm run dev          # http://localhost:4000
```

Default login after seed: **admin@fleetflow.com** / **Admin123!**

### 3. Flutter App

Generate platform folders (first time only), then run:

```bash
cd app
flutter pub get
# Generate platform files if missing (run from app folder):
# flutter create . --project-name fleetflow
flutter run
```

**API base URL:** Edit `app/lib/config/api_config.dart` and set `baseUrl` to your backend (e.g. `http://10.0.2.2:4000/api` for Android emulator, or your machine IP for a physical device).

---

## Features Implemented

| Page | Purpose |
|------|--------|
| **Login** | Email/password, RBAC (Manager, Dispatcher, Safety Officer, Financial Analyst) |
| **Command Center** | KPIs (Active Fleet, Maintenance Alerts, Utilization %, Pending Cargo), filters by type/status, vehicle table |
| **Vehicle Registry** | CRUD, license plate (unique), max capacity, odometer, Out of Service toggle |
| **Trip Dispatcher** | Create trip (vehicle + driver), cargo weight ≤ max capacity check, lifecycle: Draft → Dispatched → Completed/Cancelled |
| **Maintenance** | Service logs; adding a log sets vehicle to "In Shop" (hidden from dispatcher); complete log sets back to Available when no other open logs |
| **Fuel & Expenses** | Fuel logs (liters, cost, date); operational cost = fuel + maintenance per vehicle |
| **Drivers** | CRUD, license expiry (blocks assignment if expired), safety score, status: On Duty / Off Duty / Suspended |
| **Analytics** | Fuel efficiency (km/L), vehicle ROI, CSV export (trips, fuel) |

## API Overview

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/api/auth/login` | Login |
| GET | `/api/auth/me` | Current user (auth) |
| GET | `/api/dashboard/kpis` | Dashboard KPIs |
| GET | `/api/dashboard/vehicles` | Vehicles (optional type/status) |
| GET | `/api/vehicles` | All vehicles |
| GET | `/api/vehicles/available` | Available only (dispatcher) |
| GET/POST/PATCH | `/api/vehicles/:id` | Vehicle CRUD |
| GET | `/api/drivers` | All drivers |
| GET | `/api/drivers/available` | Available drivers (valid license, not suspended/on trip) |
| GET/POST/PATCH | `/api/drivers/:id` | Driver CRUD |
| GET/POST | `/api/cargo` | Cargo list/create |
| GET/POST/PATCH | `/api/trips` | Trips, create (with validation), status update |
| GET/POST/PATCH | `/api/maintenance` | Maintenance logs (vehicle → In Shop on add) |
| GET/POST | `/api/fuel` | Fuel logs |
| GET/POST | `/api/expenses` | Other expenses |
| GET | `/api/analytics/fuel-efficiency` | km/L per vehicle |
| GET | `/api/analytics/vehicle-roi` | ROI per vehicle |
| GET | `/api/analytics/operational-cost` | Fuel + maintenance per vehicle |
| GET | `/api/analytics/export/csv?type=trips|fuel` | CSV export |

All routes except `/api/auth/login` and `/api/auth/forgot-password` require header: `Authorization: Bearer <token>`.

## Project Structure

```
FleetFlow/
├── backend/                 # Node.js + Express API
│   ├── src/
│   │   ├── db/              # schema, migrate, seed, connection
│   │   ├── middleware/      # auth, RBAC
│   │   ├── routes/          # auth, dashboard, vehicles, drivers, trips, maintenance, fuel, expenses, analytics
│   │   └── server.js
│   ├── .env.example
│   └── package.json
├── app/                     # Flutter app
│   ├── lib/
│   │   ├── config/          # API base URL
│   │   ├── models/          # user, vehicle, driver, trip, KPIs
│   │   ├── providers/       # auth
│   │   ├── screens/         # login, dashboard, vehicles, trips, maintenance, fuel, drivers, analytics
│   │   └── services/       # API + token storage
│   └── pubspec.yaml
└── README.md
```

## Logic Summary

1. **Vehicle intake:** Add vehicle → status Available.
2. **Driver compliance:** License expiry checked; expired or suspended drivers are not offered in dispatcher.
3. **Dispatching:** Select available vehicle + available driver; cargo weight must be ≤ vehicle max capacity; on Dispatch → vehicle and driver status On Trip.
4. **Completion:** Mark trip Completed with final odometer → vehicle and driver back to Available.
5. **Maintenance:** New service log → vehicle status In Shop (removed from available list); when log completed and no other open logs → vehicle back to Available.
6. **Analytics:** Fuel efficiency and operational cost (fuel + maintenance) computed per vehicle; ROI uses acquisition cost.
