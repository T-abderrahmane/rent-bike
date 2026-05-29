# New Backend Integration

This project now uses the local backend in:
- ../bike_backend

Base API URL:
- http://localhost:8080/api/v1

## Run backend

From bike_backend:
1. npm install
2. copy .env.example to .env
3. set DB credentials in .env
4. npm run dev

## Demo credentials

- Admin: admin@bike.local / admin1234
- Rider: demo@bike.local / demo1234

## Notes

- Admin panel uses Vite proxy for /api/v1 -> http://localhost:8080
- Flutter app uses ApiConstants.baseUrl for localhost:8080
- Backend persistence is SQL (MySQL or PostgreSQL), not JSON files.
