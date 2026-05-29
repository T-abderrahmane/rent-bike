import knex from 'knex';

const DB_CLIENT = process.env.DB_CLIENT === 'pg' ? 'pg' : 'mysql2';

const connection =
  DB_CLIENT === 'pg'
    ? process.env.DATABASE_URL
      ? {
          connectionString: process.env.DATABASE_URL,
          ssl: process.env.DB_SSL === 'false' ? false : { rejectUnauthorized: false },
        }
      : {
          host: process.env.DB_HOST || '127.0.0.1',
          port: Number(process.env.DB_PORT || 5432),
          user: process.env.DB_USER || 'postgres',
          password: process.env.DB_PASSWORD || 'postgres',
          database: process.env.DB_NAME || 'bike_rental',
        }
    : {
        host: process.env.DB_HOST || '127.0.0.1',
        port: Number(process.env.DB_PORT || 3306),
        user: process.env.DB_USER || 'root',
        password: process.env.DB_PASSWORD || 'root',
        database: process.env.DB_NAME || 'BikeRentalDB',
      };

const db = knex({
  client: DB_CLIENT,
  connection,
  pool: { min: 0, max: 10 },
});

let initialized = false;

function toBoolean(value) {
  if (typeof value === 'boolean') return value;
  if (typeof value === 'number') return value === 1;
  if (typeof value === 'string') return value === '1' || value.toLowerCase() === 'true';
  return false;
}

function toNullableNumber(value) {
  if (value === null || value === undefined) return null;
  const asNumber = Number(value);
  return Number.isNaN(asNumber) ? null : asNumber;
}

function normalizeDate(value) {
  if (!value) return null;
  if (value instanceof Date) return value.toISOString();
  return String(value);
}

function baseSeed() {
  return {
    users: [
      {
        userId: 1,
        name: 'Demo Rider',
        email: 'demo@bike.local',
        password: 'demo1234',
        phone: '+213555000111',
        pointBalance: 500,
        isVerified: true,
        verificationStatus: 'verified',
        verificationDocument: null,
        verificationReason: null,
        registrationDate: '2026-01-01T10:00:00.000Z',
        isActive: true,
        userType: 'user',
      },
      {
        userId: 2,
        name: 'Admin User',
        email: 'admin@bike.local',
        password: 'admin1234',
        phone: '+213555000222',
        pointBalance: 0,
        isVerified: true,
        verificationStatus: 'verified',
        verificationDocument: null,
        verificationReason: null,
        registrationDate: '2026-01-02T10:00:00.000Z',
        isActive: true,
        userType: 'admin',
      },
    ],
    stations: [
      {
        stationId: 1,
        name: 'Algiers Center',
        address: 'Didouche Mourad, Algiers',
        latitude: 36.7538,
        longitude: 3.0588,
        capacity: 20,
      },
      {
        stationId: 2,
        name: 'Bab Ezzouar',
        address: 'Bab Ezzouar, Algiers',
        latitude: 36.7244,
        longitude: 3.1829,
        capacity: 24,
      },
      {
        stationId: 3,
        name: 'Oran Downtown',
        address: 'Boulevard Front de Mer, Oran',
        latitude: 35.6981,
        longitude: -0.6348,
        capacity: 18,
      },
    ],
    salesPoints: [
      {
        salesPointId: 1,
        name: 'Downtown Vendor',
        address: 'Didouche Mourad, Algiers',
        latitude: 36.7531,
        longitude: 3.0596,
        isActive: true,
      },
      {
        salesPointId: 2,
        name: 'Bab Ezzouar Kiosk',
        address: 'Bab Ezzouar Shopping Center, Algiers',
        latitude: 36.7249,
        longitude: 3.1844,
        isActive: true,
      },
      {
        salesPointId: 3,
        name: 'Oran Vendor',
        address: 'Front de Mer, Oran',
        latitude: 35.6989,
        longitude: -0.6332,
        isActive: true,
      },
    ],
    bikes: [
      {
        bikeId: 1,
        model: 'Urban One',
        serialNumber: 'BK-ALG-001',
        currentStationId: 1,
        status: 'available',
        batteryLevel: 87,
        qrCode: 'BK-ALG-001',
      },
      {
        bikeId: 2,
        model: 'Urban One',
        serialNumber: 'BK-ALG-002',
        currentStationId: 1,
        status: 'available',
        batteryLevel: 72,
        qrCode: 'BK-ALG-002',
      },
      {
        bikeId: 3,
        model: 'City Pro',
        serialNumber: 'BK-ALG-003',
        currentStationId: 2,
        status: 'available',
        batteryLevel: 65,
        qrCode: 'BK-ALG-003',
      },
      {
        bikeId: 4,
        model: 'City Pro',
        serialNumber: 'BK-ORN-004',
        currentStationId: 3,
        status: 'available',
        batteryLevel: 91,
        qrCode: 'BK-ORN-004',
      },
    ],
  };
}

async function ensureTables() {
  if (!(await db.schema.hasTable('users'))) {
    await db.schema.createTable('users', (table) => {
      table.integer('userId').primary();
      table.string('name').notNullable();
      table.string('email').notNullable();
      table.string('password').notNullable();
      table.string('phone');
      table.float('pointBalance').notNullable().defaultTo(0);
      table.boolean('isVerified').notNullable().defaultTo(false);
      table.string('verificationStatus').notNullable().defaultTo('unverified');
      table.string('verificationDocument');
      table.string('verificationReason');
      table.string('registrationDate');
      table.boolean('isActive').notNullable().defaultTo(true);
      table.string('userType').notNullable().defaultTo('user');
    });
  }

  if (!(await db.schema.hasTable('stations'))) {
    await db.schema.createTable('stations', (table) => {
      table.integer('stationId').primary();
      table.string('name').notNullable();
      table.string('address');
      table.float('latitude').notNullable();
      table.float('longitude').notNullable();
      table.integer('capacity').notNullable().defaultTo(0);
    });
  }

  if (!(await db.schema.hasTable('sales_points'))) {
    await db.schema.createTable('sales_points', (table) => {
      table.integer('salesPointId').primary();
      table.string('name').notNullable();
      table.string('address');
      table.float('latitude').notNullable();
      table.float('longitude').notNullable();
      table.boolean('isActive').notNullable().defaultTo(true);
    });
  }

  if (!(await db.schema.hasTable('bikes'))) {
    await db.schema.createTable('bikes', (table) => {
      table.integer('bikeId').primary();
      table.string('model');
      table.string('serialNumber').notNullable();
      table.integer('currentStationId');
      table.string('status').notNullable().defaultTo('available');
      table.float('batteryLevel');
      table.string('qrCode');
    });
  }

  if (!(await db.schema.hasTable('rentals'))) {
    await db.schema.createTable('rentals', (table) => {
      table.integer('rentalId').primary();
      table.integer('userId').notNullable();
      table.integer('bikeId').notNullable();
      table.string('bikeModel');
      table.integer('startStationId').notNullable();
      table.string('startStationName');
      table.integer('endStationId');
      table.string('endStationName');
      table.string('startTime');
      table.string('endTime');
      table.integer('durationMinutes');
      table.float('pointsDeducted');
      table.string('status').notNullable().defaultTo('active');
    });
  }

  if (!(await db.schema.hasTable('point_transactions'))) {
    await db.schema.createTable('point_transactions', (table) => {
      table.integer('transactionId').primary();
      table.integer('userId').notNullable();
      table.string('transactionRef');
      table.float('pointsAdded').notNullable().defaultTo(0);
      table.float('amountPaid');
      table.string('paymentMethod');
      table.string('reason');
      table.string('transactionDate');
    });
  } else if (!(await db.schema.hasColumn('point_transactions', 'reason'))) {
    await db.schema.alterTable('point_transactions', (table) => {
      table.string('reason');
    });
  }

  if (!(await db.schema.hasTable('refresh_tokens'))) {
    await db.schema.createTable('refresh_tokens', (table) => {
      table.string('id').primary();
      table.integer('userId').notNullable();
      table.text('token').notNullable();
      table.string('createdAt');
    });
  }
}

async function ensureSeed() {
  const [{ total }] = await db('users').count('* as total');
  if (Number(total) > 0) return;

  const seed = baseSeed();
  await db.transaction(async (trx) => {
    await trx('users').insert(seed.users);
    await trx('stations').insert(seed.stations);
    await trx('sales_points').insert(seed.salesPoints);
    await trx('bikes').insert(seed.bikes);
  });
}

export async function initStore() {
  if (initialized) return;
  await ensureTables();
  await ensureSeed();
  initialized = true;
}

export async function readDb() {
  await initStore();
  const [users, stations, salesPoints, bikes, rentals, pointTransactions, refreshTokens] = await Promise.all([
    db('users').select('*'),
    db('stations').select('*'),
    db('sales_points').select('*'),
    db('bikes').select('*'),
    db('rentals').select('*'),
    db('point_transactions').select('*'),
    db('refresh_tokens').select('*'),
  ]);

  return {
    users: users.map((u) => ({
      ...u,
      userId: Number(u.userId),
      pointBalance: Number(u.pointBalance || 0),
      isVerified: toBoolean(u.isVerified),
        verificationStatus: u.verificationStatus || 'unverified',
        verificationDocument: u.verificationDocument || null,
        verificationReason: u.verificationReason || null,
      isActive: toBoolean(u.isActive),
      registrationDate: normalizeDate(u.registrationDate),
    })),
    stations: stations.map((s) => ({
      ...s,
      stationId: Number(s.stationId),
      latitude: Number(s.latitude),
      longitude: Number(s.longitude),
      capacity: Number(s.capacity || 0),
    })),
    salesPoints: salesPoints.map((p) => ({
      ...p,
      salesPointId: Number(p.salesPointId),
      latitude: Number(p.latitude),
      longitude: Number(p.longitude),
      isActive: toBoolean(p.isActive),
    })),
    bikes: bikes.map((b) => ({
      ...b,
      bikeId: Number(b.bikeId),
      currentStationId: toNullableNumber(b.currentStationId),
      batteryLevel: toNullableNumber(b.batteryLevel),
    })),
    rentals: rentals.map((r) => ({
      ...r,
      rentalId: Number(r.rentalId),
      userId: Number(r.userId),
      bikeId: Number(r.bikeId),
      startStationId: Number(r.startStationId),
      endStationId: toNullableNumber(r.endStationId),
      durationMinutes: toNullableNumber(r.durationMinutes),
      pointsDeducted: toNullableNumber(r.pointsDeducted),
      startTime: normalizeDate(r.startTime),
      endTime: normalizeDate(r.endTime),
    })),
    pointTransactions: pointTransactions.map((t) => ({
      ...t,
      transactionId: Number(t.transactionId),
      userId: Number(t.userId),
      pointsAdded: Number(t.pointsAdded || 0),
      amountPaid: toNullableNumber(t.amountPaid),
      reason: t.reason ?? null,
      transactionDate: normalizeDate(t.transactionDate),
    })),
    refreshTokens: refreshTokens.map((t) => ({
      ...t,
      userId: Number(t.userId),
      createdAt: normalizeDate(t.createdAt),
    })),
  };
}

export async function writeDb(state) {
  await initStore();
  await db.transaction(async (trx) => {
    await trx('refresh_tokens').del();
    await trx('point_transactions').del();
    await trx('rentals').del();
    await trx('bikes').del();
    await trx('sales_points').del();
    await trx('stations').del();
    await trx('users').del();

    if (state.users.length) await trx('users').insert(state.users);
    if (state.stations.length) await trx('stations').insert(state.stations);
    if (state.salesPoints?.length) await trx('sales_points').insert(state.salesPoints);
    if (state.bikes.length) await trx('bikes').insert(state.bikes);
    if (state.rentals.length) await trx('rentals').insert(state.rentals);
    if (state.pointTransactions.length) await trx('point_transactions').insert(state.pointTransactions);
    if (state.refreshTokens.length) await trx('refresh_tokens').insert(state.refreshTokens);
  });
}

export function nextId(items, key) {
  if (!items.length) return 1;
  return Math.max(...items.map((item) => Number(item[key] || 0))) + 1;
}
