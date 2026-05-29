# GO BIKE Deployment

## Flutter app

Build with a production API URL:

```bash
flutter build web --dart-define=GO_BIKE_API_URL=https://your-backend.onrender.com/api/v1
```

For Android release builds, pass the same define:

```bash
flutter build apk --release --dart-define=GO_BIKE_API_URL=https://your-backend.onrender.com/api/v1
```

## Admin panel

Create a production `.env` in `adminpanal__-main/admin-panel/`:

```bash
VITE_API_URL=https://your-backend.onrender.com/api/v1
```

Then build:

```bash
npm run build
```