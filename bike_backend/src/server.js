import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import { customAlphabet } from 'nanoid';
import { authRequired, roleRequired, signAccessToken, signRefreshToken, verifyRefreshToken } from './auth.js';
import { initStore, nextId, readDb, writeDb } from './store.js';
import fs from 'fs';
import path from 'path';

const UPLOAD_DIR = path.join(process.cwd(), 'uploads', 'verifications');
if (!fs.existsSync(UPLOAD_DIR)) {
  fs.mkdirSync(UPLOAD_DIR, { recursive: true });
}

const app = express();
const port = Number(process.env.PORT || 8080);
const tokenId = customAlphabet('0123456789abcdefghijklmnopqrstuvwxyz', 20);

const allowedOrigins = (process.env.CORS_ORIGINS || '')
  .split(',')
  .map((v) => v.trim())
  .filter(Boolean);

const asyncHandler =
  (fn) =>
  (req, res, next) =>
    Promise.resolve(fn(req, res, next)).catch(next);

app.use(
  cors({
    origin: (origin, callback) => {
      if (!origin || !allowedOrigins.length || allowedOrigins.includes(origin)) {
        callback(null, true);
        return;
      }
      callback(new Error('CORS blocked'));
    },
  }),
);
app.use(express.json());

// Serve uploaded verification documents
app.use('/uploads', express.static(path.join(process.cwd(), 'uploads')));

function ok(res, data, message = 'Operation successful') {
  return res.status(200).json({ success: true, data, message });
}

function created(res, data, message = 'Resource created') {
  return res.status(201).json({ success: true, data, message });
}

function fail(res, status, message) {
  return res.status(status).json({ success: false, data: null, message });
}

function findUserById(db, userId) {
  return db.users.find((u) => u.userId === Number(userId));
}

function sanitizeUser(user) {
  const { password, ...safe } = user;
  return safe;
}

function withStationInfo(db, bike) {
  const station = db.stations.find((s) => s.stationId === bike.currentStationId);
  return {
    ...bike,
    stationName: station?.name || null,
    latitude: station?.latitude || null,
    longitude: station?.longitude || null,
  };
}

function stationWithAvailable(db, station) {
  const availableBikes = db.bikes.filter(
    (bike) => bike.currentStationId === station.stationId && bike.status === 'available',
  ).length;
  return { ...station, availableBikes };
}

function salesPointView(point) {
  return {
    ...point,
    isActive: Boolean(point.isActive),
  };
}

function distanceKm(lat1, lon1, lat2, lon2) {
  const toRad = (deg) => (deg * Math.PI) / 180;
  const earth = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) * Math.sin(dLon / 2);
  return earth * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

app.get('/health', asyncHandler(async (_req, res) => ok(res, { status: 'ok' })));

app.post('/api/v1/auth/register', asyncHandler(async (req, res) => {
  const db = await readDb();
  const { name, email, password, phone } = req.body || {};

  if (!name || !email || !password) return fail(res, 400, 'name, email and password are required');
  if (db.users.some((u) => u.email.toLowerCase() === String(email).toLowerCase())) {
    return fail(res, 409, 'Email already exists');
  }

  const newUser = {
    userId: nextId(db.users, 'userId'),
    name: String(name),
    email: String(email).toLowerCase(),
    password: String(password),
    phone: phone ? String(phone) : null,
    pointBalance: 0,
    isVerified: false,
    verificationStatus: 'pending',
    verificationDocument: null,
    verificationReason: null,
    registrationDate: new Date().toISOString(),
    isActive: true,
    userType: 'user',
  };

  db.users.push(newUser);
  await writeDb(db);
  return created(res, sanitizeUser(newUser), 'User registered');
}));

app.post('/api/v1/auth/login', asyncHandler(async (req, res) => {
  const db = await readDb();
  const { email, password } = req.body || {};
  const user = db.users.find((u) => u.email === String(email).toLowerCase());

  if (!user || user.password !== password) return fail(res, 401, 'Invalid email or password');
  if (!user.isActive) return fail(res, 403, 'User account is disabled');

  const token = signAccessToken(user);
  const refreshToken = signRefreshToken(user);
  db.refreshTokens.push({
    id: tokenId(),
    userId: user.userId,
    token: refreshToken,
    createdAt: new Date().toISOString(),
  });
  await writeDb(db);

  return ok(res, { token, refreshToken }, 'Login successful');
}));

app.post('/api/v1/auth/refresh-token', asyncHandler(async (req, res) => {
  const db = await readDb();
  const incoming = req.body?.refreshToken;
  if (!incoming) return fail(res, 400, 'refreshToken is required');

  try {
    const payload = verifyRefreshToken(String(incoming));
    const found = db.refreshTokens.find((item) => item.token === incoming);
    if (!found) return fail(res, 401, 'Refresh token not recognized');

    const user = findUserById(db, payload.userId);
    if (!user || !user.isActive) return fail(res, 401, 'User no longer active');

    db.refreshTokens = db.refreshTokens.filter((item) => item.token !== incoming);
    const token = signAccessToken(user);
    const refreshToken = signRefreshToken(user);
    db.refreshTokens.push({
      id: tokenId(),
      userId: user.userId,
      token: refreshToken,
      createdAt: new Date().toISOString(),
    });
    await writeDb(db);
    return ok(res, { token, refreshToken }, 'Token refreshed');
  } catch {
    return fail(res, 401, 'Invalid refresh token');
  }
}));

app.post('/api/v1/auth/logout', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const token = req.body?.refreshToken;
  if (token) {
    db.refreshTokens = db.refreshTokens.filter((item) => item.token !== token);
    await writeDb(db);
  }
  return ok(res, null, 'Logged out');
}));

app.get('/api/v1/auth/me', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.user.userId);
  if (!user) return fail(res, 404, 'User not found');
  return ok(res, sanitizeUser(user));
}));

app.get('/api/v1/users/profile', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.user.userId);
  if (!user) return fail(res, 404, 'User not found');
  return ok(res, sanitizeUser(user));
}));

app.put('/api/v1/users/profile', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.user.userId);
  if (!user) return fail(res, 404, 'User not found');

  if (typeof req.body?.name === 'string' && req.body.name.trim()) user.name = req.body.name.trim();
  if (typeof req.body?.phone === 'string') user.phone = req.body.phone.trim() || null;

  await writeDb(db);
  return ok(res, sanitizeUser(user), 'Profile updated');
}));

app.get('/api/v1/users/verification-status', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.user.userId);
  if (!user) return fail(res, 404, 'User not found');
  return ok(res, { isVerified: user.isVerified });
}));

app.get('/api/v1/stations', authRequired, asyncHandler(async (_req, res) => {
  const db = await readDb();
  return ok(res, db.stations.map((station) => stationWithAvailable(db, station)));
}));

app.get('/api/v1/stations/list', authRequired, asyncHandler(async (_req, res) => {
  const db = await readDb();
  return ok(res, db.stations.map((station) => stationWithAvailable(db, station)));
}));

app.get('/api/v1/stations/:id', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const station = db.stations.find((s) => s.stationId === Number(req.params.id));
  if (!station) return fail(res, 404, 'Station not found');
  return ok(res, stationWithAvailable(db, station));
}));

app.get('/api/v1/stations/nearby', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const lat = Number(req.query.lat);
  const lon = Number(req.query.lon);
  const radius = Number(req.query.radius || 5);
  if (Number.isNaN(lat) || Number.isNaN(lon)) return fail(res, 400, 'lat and lon query params are required');

  const nearby = db.stations
    .map((station) => ({
      ...stationWithAvailable(db, station),
      distanceKm: distanceKm(lat, lon, station.latitude, station.longitude),
    }))
    .filter((station) => station.distanceKm <= radius)
    .sort((a, b) => a.distanceKm - b.distanceKm)
    .map(({ distanceKm: _distance, ...station }) => station);

  return ok(res, nearby);
}));

app.get('/api/v1/sales-points', authRequired, asyncHandler(async (_req, res) => {
  const db = await readDb();
  return ok(res, db.salesPoints.map((point) => salesPointView(point)));
}));

app.get('/api/v1/sales-points/list', authRequired, asyncHandler(async (_req, res) => {
  const db = await readDb();
  return ok(res, db.salesPoints.map((point) => salesPointView(point)));
}));

app.get('/api/v1/bikes/available', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const stationId = Number(req.query.stationId);
  if (Number.isNaN(stationId)) return fail(res, 400, 'stationId query param is required');

  const bikes = db.bikes
    .filter((bike) => bike.currentStationId === stationId && bike.status === 'available')
    .map((bike) => withStationInfo(db, bike));

  return ok(res, bikes);
}));

app.get('/api/v1/bikes/:id/status', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const bike = db.bikes.find((item) => item.bikeId === Number(req.params.id));
  if (!bike) return fail(res, 404, 'Bike not found');
  return ok(res, withStationInfo(db, bike));
}));

app.post('/api/v1/rentals/start', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.user.userId);
  const bikeId = Number(req.body?.bikeId);
  const startStationId = Number(req.body?.startStationId);

  if (!user) return fail(res, 404, 'User not found');
  if (!user.isVerified || user.verificationStatus !== 'verified') {
    return fail(res, 403, 'Verify your ID before starting a ride');
  }
  if (Number(user.pointBalance || 0) <= 0) return fail(res, 409, 'You need points to start a ride');
  if (Number.isNaN(bikeId) || Number.isNaN(startStationId)) return fail(res, 400, 'bikeId and startStationId are required');

  const existingActive = db.rentals.find((r) => r.userId === user.userId && (r.status === 'active' || r.status === 'ongoing'));
  if (existingActive) return fail(res, 409, 'You already have an active rental');

  const bike = db.bikes.find((item) => item.bikeId === bikeId);
  if (!bike || bike.status !== 'available' || bike.currentStationId !== startStationId) {
    return fail(res, 409, 'Bike is not available at this station');
  }

  const rental = {
    rentalId: nextId(db.rentals, 'rentalId'),
    userId: user.userId,
    bikeId: bike.bikeId,
    bikeModel: bike.model,
    startStationId,
    startStationName: db.stations.find((s) => s.stationId === startStationId)?.name || null,
    endStationId: null,
    endStationName: null,
    startTime: new Date().toISOString(),
    endTime: null,
    durationMinutes: null,
    pointsDeducted: null,
    status: 'active',
  };

  bike.status = 'in_use';
  bike.currentStationId = null;
  db.rentals.push(rental);
  await writeDb(db);

  return created(res, rental, 'Rental started');
}));

app.get('/api/v1/rentals/active', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const active = db.rentals
    .filter((r) => r.userId === req.user.userId && (r.status === 'active' || r.status === 'ongoing'))
    .sort((a, b) => new Date(b.startTime).getTime() - new Date(a.startTime).getTime())[0];

  if (!active) return fail(res, 404, 'No active rental');
  return ok(res, active);
}));

app.post('/api/v1/rentals/end/:id', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const rental = db.rentals.find((r) => r.rentalId === Number(req.params.id) && r.userId === req.user.userId);
  const endStationId = Number(req.body?.endStationId);

  if (!rental) return fail(res, 404, 'Rental not found');
  if (!(rental.status === 'active' || rental.status === 'ongoing')) return fail(res, 409, 'Rental is already ended');
  if (Number.isNaN(endStationId)) return fail(res, 400, 'endStationId is required');

  const station = db.stations.find((s) => s.stationId === endStationId);
  if (!station) return fail(res, 404, 'End station not found');

  const bike = db.bikes.find((b) => b.bikeId === rental.bikeId);
  if (!bike) return fail(res, 404, 'Bike not found');

  const endTime = new Date();
  const startTime = new Date(rental.startTime);
  const durationMinutes = Math.max(1, Math.ceil((endTime.getTime() - startTime.getTime()) / 60000));
  const pointsDeducted = Number((durationMinutes * 1.5).toFixed(1));

  const user = findUserById(db, rental.userId);
  if (!user) return fail(res, 404, 'User not found');
  if (user.pointBalance < pointsDeducted) return fail(res, 409, 'Insufficient points to end rental');

  rental.endStationId = endStationId;
  rental.endStationName = station.name;
  rental.endTime = endTime.toISOString();
  rental.durationMinutes = durationMinutes;
  rental.pointsDeducted = pointsDeducted;
  rental.status = 'completed';

  user.pointBalance = Number((user.pointBalance - pointsDeducted).toFixed(1));

  bike.status = 'available';
  bike.currentStationId = endStationId;

  db.pointTransactions.unshift({
    transactionId: nextId(db.pointTransactions, 'transactionId'),
    userId: user.userId,
    transactionRef: `RIDE-${rental.rentalId}`,
    pointsAdded: -pointsDeducted,
    amountPaid: null,
    paymentMethod: 'ride',
    transactionDate: endTime.toISOString(),
  });

  await writeDb(db);
  return ok(res, rental, 'Rental ended successfully');
}));

app.get('/api/v1/rentals/history', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const isAdmin = req.user.userType === 'admin' || req.user.userType === 'super_admin';
  const data = isAdmin ? db.rentals : db.rentals.filter((r) => r.userId === req.user.userId);
  const sorted = [...data].sort((a, b) => new Date(b.startTime).getTime() - new Date(a.startTime).getTime());
  return ok(res, sorted);
}));

app.get('/api/v1/points/balance', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.user.userId);
  if (!user) return fail(res, 404, 'User not found');
  return ok(res, { balance: user.pointBalance, pointBalance: user.pointBalance });
}));

app.post('/api/v1/points/purchase', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.user.userId);
  if (!user) return fail(res, 404, 'User not found');

  const amountRaw = req.body?.amountPaid ?? req.body?.amount;
  const amount = Number(amountRaw);
  const paymentMethod = String(req.body?.paymentMethod || 'card');
  if (Number.isNaN(amount) || amount <= 0) return fail(res, 400, 'amount must be > 0');

  const pointsAdded = Number((amount * 10).toFixed(1));
  user.pointBalance = Number((user.pointBalance + pointsAdded).toFixed(1));

  const txn = {
    transactionId: nextId(db.pointTransactions, 'transactionId'),
    userId: user.userId,
    transactionRef: `TOPUP-${Date.now()}`,
    pointsAdded,
    amountPaid: amount,
    paymentMethod,
    transactionDate: new Date().toISOString(),
  };

  db.pointTransactions.unshift(txn);
  await writeDb(db);
  return created(res, txn, 'Points purchased');
}));

app.get('/api/v1/points/transactions', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const txns = db.pointTransactions.filter((t) => t.userId === req.user.userId);
  return ok(res, txns);
}));

app.get('/api/v1/admin/dashboard', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (_req, res) => {
  const db = await readDb();
  const activeRentals = db.rentals.filter((r) => r.status === 'active' || r.status === 'ongoing').length;
  const totalUsers = db.users.filter((u) => u.userType === 'user').length;
  const availableBikes = db.bikes.filter((b) => b.status === 'available').length;
  return ok(res, {
    totalUsers,
    totalStations: db.stations.length,
    totalBikes: db.bikes.length,
    availableBikes,
    activeRentals,
  });
}));

app.get('/api/v1/admin/stations', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (_req, res) => {
  const db = await readDb();
  return ok(res, db.stations.map((station) => stationWithAvailable(db, station)));
}));

app.get('/api/v1/admin/sales-points', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (_req, res) => {
  const db = await readDb();
  return ok(res, db.salesPoints.map((point) => salesPointView(point)));
}));

app.post('/api/v1/admin/sales-points', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const { name, address, latitude, longitude, isActive } = req.body || {};
  const lat = Number(latitude);
  const lon = Number(longitude);

  if (!name || Number.isNaN(lat) || Number.isNaN(lon)) {
    return fail(res, 400, 'name, latitude and longitude are required');
  }

  const point = {
    salesPointId: nextId(db.salesPoints, 'salesPointId'),
    name: String(name),
    address: address ? String(address) : null,
    latitude: lat,
    longitude: lon,
    isActive: Boolean(isActive ?? true),
  };

  db.salesPoints.push(point);
  await writeDb(db);
  return created(res, salesPointView(point), 'Sales point created');
}));

app.put('/api/v1/admin/sales-points/:id', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const point = db.salesPoints.find((item) => item.salesPointId === Number(req.params.id));
  if (!point) return fail(res, 404, 'Sales point not found');

  if (typeof req.body?.name === 'string' && req.body.name.trim()) point.name = req.body.name.trim();
  if (typeof req.body?.address === 'string') point.address = req.body.address.trim() || null;
  if (req.body?.latitude !== undefined) {
    const lat = Number(req.body.latitude);
    if (Number.isNaN(lat)) return fail(res, 400, 'latitude must be a number');
    point.latitude = lat;
  }
  if (req.body?.longitude !== undefined) {
    const lon = Number(req.body.longitude);
    if (Number.isNaN(lon)) return fail(res, 400, 'longitude must be a number');
    point.longitude = lon;
  }
  if (req.body?.isActive !== undefined) point.isActive = Boolean(req.body.isActive);

  await writeDb(db);
  return ok(res, salesPointView(point), 'Sales point updated');
}));

app.delete('/api/v1/admin/sales-points/:id', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const salesPointId = Number(req.params.id);
  const point = db.salesPoints.find((item) => item.salesPointId === salesPointId);
  if (!point) return fail(res, 404, 'Sales point not found');

  db.salesPoints = db.salesPoints.filter((item) => item.salesPointId !== salesPointId);
  await writeDb(db);
  return ok(res, null, 'Sales point deleted');
}));

app.post('/api/v1/admin/stations', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const { name, address, latitude, longitude, capacity } = req.body || {};
  const lat = Number(latitude);
  const lon = Number(longitude);
  const cap = Number(capacity || 0);

  if (!name || Number.isNaN(lat) || Number.isNaN(lon)) {
    return fail(res, 400, 'name, latitude and longitude are required');
  }

  const station = {
    stationId: nextId(db.stations, 'stationId'),
    name: String(name),
    address: address ? String(address) : null,
    latitude: lat,
    longitude: lon,
    capacity: Number.isNaN(cap) ? 0 : cap,
  };

  db.stations.push(station);
  await writeDb(db);
  return created(res, stationWithAvailable(db, station), 'Station created');
}));

app.put('/api/v1/admin/stations/:id', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const station = db.stations.find((s) => s.stationId === Number(req.params.id));
  if (!station) return fail(res, 404, 'Station not found');

  if (typeof req.body?.name === 'string' && req.body.name.trim()) station.name = req.body.name.trim();
  if (typeof req.body?.address === 'string') station.address = req.body.address.trim() || null;
  if (req.body?.latitude !== undefined) {
    const lat = Number(req.body.latitude);
    if (Number.isNaN(lat)) return fail(res, 400, 'latitude must be a number');
    station.latitude = lat;
  }
  if (req.body?.longitude !== undefined) {
    const lon = Number(req.body.longitude);
    if (Number.isNaN(lon)) return fail(res, 400, 'longitude must be a number');
    station.longitude = lon;
  }
  if (req.body?.capacity !== undefined) {
    const cap = Number(req.body.capacity);
    if (Number.isNaN(cap) || cap < 0) return fail(res, 400, 'capacity must be >= 0');
    station.capacity = cap;
  }

  await writeDb(db);
  return ok(res, stationWithAvailable(db, station), 'Station updated');
}));

app.delete('/api/v1/admin/stations/:id', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const stationId = Number(req.params.id);
  const station = db.stations.find((s) => s.stationId === stationId);
  if (!station) return fail(res, 404, 'Station not found');

  const hasBikes = db.bikes.some((bike) => bike.currentStationId === stationId);
  if (hasBikes) {
    return fail(res, 409, 'Cannot delete station with parked bikes. Move bikes first.');
  }

  db.stations = db.stations.filter((s) => s.stationId !== stationId);
  await writeDb(db);
  return ok(res, null, 'Station deleted');
}));

app.get('/api/v1/admin/bikes', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (_req, res) => {
  const db = await readDb();
  return ok(res, db.bikes.map((bike) => withStationInfo(db, bike)));
}));

app.post('/api/v1/admin/bikes', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const { model, serialNumber, currentStationId, batteryLevel, status, qrCode } = req.body || {};
  const stationId = Number(currentStationId);
  if (!serialNumber) return fail(res, 400, 'serialNumber is required');
  if (!Number.isNaN(stationId) && !db.stations.some((s) => s.stationId === stationId)) {
    return fail(res, 404, 'Station not found');
  }

  const bike = {
    bikeId: nextId(db.bikes, 'bikeId'),
    model: model ? String(model) : null,
    serialNumber: String(serialNumber),
    currentStationId: Number.isNaN(stationId) ? null : stationId,
    status: status ? String(status) : 'available',
    batteryLevel: batteryLevel === undefined ? null : Number(batteryLevel),
    qrCode: qrCode ? String(qrCode) : String(serialNumber),
  };

  db.bikes.push(bike);
  await writeDb(db);
  return created(res, withStationInfo(db, bike), 'Bike created');
}));

app.put('/api/v1/admin/bikes/:id', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const bike = db.bikes.find((item) => item.bikeId === Number(req.params.id));
  if (!bike) return fail(res, 404, 'Bike not found');

  if (typeof req.body?.model === 'string') bike.model = req.body.model.trim() || null;
  if (typeof req.body?.serialNumber === 'string' && req.body.serialNumber.trim()) {
    bike.serialNumber = req.body.serialNumber.trim();
  }
  if (typeof req.body?.status === 'string' && req.body.status.trim()) bike.status = req.body.status.trim();
  if (req.body?.batteryLevel !== undefined) {
    const battery = Number(req.body.batteryLevel);
    if (Number.isNaN(battery)) return fail(res, 400, 'batteryLevel must be a number');
    bike.batteryLevel = battery;
  }
  if (req.body?.currentStationId !== undefined) {
    if (req.body.currentStationId === null || req.body.currentStationId === '') {
      bike.currentStationId = null;
    } else {
      const stationId = Number(req.body.currentStationId);
      if (Number.isNaN(stationId)) return fail(res, 400, 'currentStationId must be a number or null');
      if (!db.stations.some((s) => s.stationId === stationId)) return fail(res, 404, 'Station not found');
      bike.currentStationId = stationId;
    }
  }

  await writeDb(db);
  return ok(res, withStationInfo(db, bike), 'Bike updated');
}));

app.delete('/api/v1/admin/bikes/:id', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const bikeId = Number(req.params.id);
  const bike = db.bikes.find((item) => item.bikeId === bikeId);
  if (!bike) return fail(res, 404, 'Bike not found');

  const activeRental = db.rentals.find((r) => r.bikeId === bikeId && (r.status === 'active' || r.status === 'ongoing'));
  if (activeRental) return fail(res, 409, 'Cannot delete bike with active rental');

  db.bikes = db.bikes.filter((item) => item.bikeId !== bikeId);
  await writeDb(db);
  return ok(res, null, 'Bike deleted');
}));

app.get('/api/v1/admin/rentals', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (_req, res) => {
  const db = await readDb();
  const rentals = db.rentals.map((rental) => ({
    ...rental,
    userName: db.users.find((u) => u.userId === rental.userId)?.name || 'Unknown',
  }));
  return ok(res, rentals);
}));

app.get('/api/v1/admin/users', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (_req, res) => {
  const db = await readDb();
  return ok(res, db.users.map((u) => sanitizeUser(u)));
}));

app.post('/api/v1/admin/users/:id/verify', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.params.id);
  if (!user) return fail(res, 404, 'User not found');

  if (user.isVerified) return ok(res, sanitizeUser(user), 'User already verified');

  user.isVerified = true;
  await writeDb(db);
  return ok(res, sanitizeUser(user), 'User verified');
}));

app.post('/api/v1/admin/users/:id/points', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.params.id);
  if (!user) return fail(res, 404, 'User not found');

  const points = Number(req.body?.points);
  const reason = typeof req.body?.reason === 'string' && req.body.reason.trim() ? req.body.reason.trim() : 'Admin credit';

  if (Number.isNaN(points) || points <= 0) {
    return fail(res, 400, 'points must be greater than 0');
  }

  user.pointBalance = Number((Number(user.pointBalance || 0) + points).toFixed(1));
  db.pointTransactions.unshift({
    transactionId: nextId(db.pointTransactions, 'transactionId'),
    userId: user.userId,
    transactionRef: `ADMIN-${Date.now()}`,
    pointsAdded: points,
    amountPaid: null,
    paymentMethod: 'admin_credit',
    transactionDate: new Date().toISOString(),
    reason,
  });

  await writeDb(db);
  return ok(res, sanitizeUser(user), 'Points added to user');
}));

// User uploads verification document (base64 data URL)
app.post('/api/v1/users/verification/upload', authRequired, asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.user.userId);
  if (!user) return fail(res, 404, 'User not found');

  const doc = String(req.body?.documentBase64 || '');
  if (!doc) return fail(res, 400, 'documentBase64 is required');

  const matches = doc.match(/^data:(image\/[^;]+);base64,(.+)$/);
  const base64 = matches ? matches[2] : doc;
  const ext = matches ? matches[1].split('/').pop() : 'bin';
  const filename = `${user.userId}_${Date.now()}.${ext}`;
  const filePath = path.join(UPLOAD_DIR, filename);
  fs.writeFileSync(filePath, Buffer.from(base64, 'base64'));

  user.verificationDocument = `/uploads/verifications/${filename}`;
  user.verificationStatus = 'pending';
  user.verificationReason = null;
  await writeDb(db);
  return ok(res, { document: user.verificationDocument }, 'Document uploaded');
}));

// Admin can upload a document on behalf of a user
app.post('/api/v1/admin/users/:id/verification', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.params.id);
  if (!user) return fail(res, 404, 'User not found');

  const doc = String(req.body?.documentBase64 || '');
  if (!doc) return fail(res, 400, 'documentBase64 is required');

  const matches = doc.match(/^data:(image\/[^;]+);base64,(.+)$/);
  const base64 = matches ? matches[2] : doc;
  const ext = matches ? matches[1].split('/').pop() : 'bin';
  const filename = `${user.userId}_${Date.now()}.${ext}`;
  const filePath = path.join(UPLOAD_DIR, filename);
  fs.writeFileSync(filePath, Buffer.from(base64, 'base64'));

  user.verificationDocument = `/uploads/verifications/${filename}`;
  user.verificationStatus = 'pending';
  user.verificationReason = null;
  await writeDb(db);
  return ok(res, { document: user.verificationDocument }, 'Document uploaded');
}));

// Admin approve/reject verification with reason
app.post('/api/v1/admin/users/:id/verification/decision', authRequired, roleRequired('admin', 'super_admin'), asyncHandler(async (req, res) => {
  const db = await readDb();
  const user = findUserById(db, req.params.id);
  if (!user) return fail(res, 404, 'User not found');

  const approved = Boolean(req.body?.approved);
  const reason = typeof req.body?.reason === 'string' ? req.body.reason.trim() : null;

  if (approved) {
    user.isVerified = true;
    user.verificationStatus = 'verified';
    user.verificationReason = reason;
  } else {
    user.isVerified = false;
    user.verificationStatus = 'rejected';
    user.verificationReason = reason;
  }

  await writeDb(db);
  return ok(res, sanitizeUser(user), approved ? 'User verified' : 'User rejected');
}));

app.use((err, _req, res, _next) => {
  return fail(res, 500, err?.message || 'Unexpected error');
});

initStore()
  .then(() => {
    app.listen(port, () => {
      console.log(`Bike backend running on http://localhost:${port}`);
    });
  })
  .catch((error) => {
    console.error('Failed to initialize store:', error);
    process.exit(1);
  });
