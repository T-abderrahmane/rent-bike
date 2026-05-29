# Bike Backend (New)

This is the new backend for both clients:
- Flutter app in rent_bike
- Admin panel in adminpanal__-main/admin-panel

## Quick start

1. Copy `.env.example` to `.env`.
2. Set your SQL connection (`DB_CLIENT=mysql2` or `DB_CLIENT=pg`). For Render, prefer `DB_CLIENT=pg` with `DATABASE_URL`.
3. Install dependencies:
   npm install
4. Start server:
   npm run dev

Server base URL:
http://localhost:8080/api/v1

## Demo accounts

- Rider: demo@bike.local / demo1234
- Admin: admin@bike.local / admin1234

## Data storage

This backend uses persistent SQL storage (MySQL or PostgreSQL).

- `DB_CLIENT=mysql2` for MySQL
- `DB_CLIENT=pg` for PostgreSQL

## Deploying on Render / Vercel

- Backend: use `render.yaml` in `bike_backend/`.
- Database: use the Render PostgreSQL database referenced by `render.yaml`.
- Admin panel: deploy `adminpanal__-main/admin-panel/` to Vercel using `vercel.json`.

If you need MySQL specifically, Render does not provide a managed MySQL service, so you will need an external MySQL host.

On first startup, tables are created automatically and demo seed data is inserted.

## Admin CRUD endpoints

New admin endpoints available:

- `GET /api/v1/admin/stations`
- `POST /api/v1/admin/stations`
- `PUT /api/v1/admin/stations/:id`
- `DELETE /api/v1/admin/stations/:id`
- `GET /api/v1/admin/bikes`
- `POST /api/v1/admin/bikes`
- `PUT /api/v1/admin/bikes/:id`
- `DELETE /api/v1/admin/bikes/:id`
