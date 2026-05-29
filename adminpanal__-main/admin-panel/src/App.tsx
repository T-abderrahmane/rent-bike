import { FormEvent, useEffect, useMemo, useState } from 'react';
import 'leaflet/dist/leaflet.css';
import { api, extractData, setToken } from './api';
import { Bike, DashboardStats, Rental, SalesPoint, Station, User } from './types';
import { CircleMarker, MapContainer, Popup, TileLayer } from 'react-leaflet';

type View = 'dashboard' | 'stations' | 'sales-points' | 'bikes' | 'rentals' | 'users';

const TOKEN_KEY = 'admin_access_token';

export function App() {
  const [token, setLocalToken] = useState<string | null>(() => localStorage.getItem(TOKEN_KEY));
  const [email, setEmail] = useState('admin@bike.local');
  const [password, setPassword] = useState('admin1234');
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [view, setView] = useState<View>('dashboard');

  const [stats, setStats] = useState<DashboardStats | null>(null);
  const [stations, setStations] = useState<Station[]>([]);
  const [salesPoints, setSalesPoints] = useState<SalesPoint[]>([]);
  const [bikes, setBikes] = useState<Bike[]>([]);
  const [rentals, setRentals] = useState<Rental[]>([]);
  const [users, setUsers] = useState<User[]>([]);
  const [creditTarget, setCreditTarget] = useState<User | null>(null);
  const [creditPoints, setCreditPoints] = useState('50');
  const [creditReason, setCreditReason] = useState('Admin credit');
  const [userFilter, setUserFilter] = useState<'all' | 'pending'>('all');

  const [stationForm, setStationForm] = useState({
    name: '',
    address: '',
    latitude: '',
    longitude: '',
    capacity: '10',
  });

  const [salesPointForm, setSalesPointForm] = useState({
    name: '',
    address: '',
    latitude: '',
    longitude: '',
    isActive: true,
  });

  const [bikeForm, setBikeForm] = useState({
    model: '',
    serialNumber: '',
    currentStationId: '',
    batteryLevel: '100',
    status: 'available',
  });

  useEffect(() => {
    setToken(token);
  }, [token]);

  useEffect(() => {
    if (!token) return;
    void loadAll();
  }, [token]);

  const cards = useMemo(
    () => [
      { label: 'Total Users', value: stats?.totalUsers ?? 0 },
      { label: 'Total Stations', value: stats?.totalStations ?? 0 },
      { label: 'Total Bikes', value: stats?.totalBikes ?? 0 },
      { label: 'Available Bikes', value: stats?.availableBikes ?? 0 },
      { label: 'Active Rentals', value: stats?.activeRentals ?? 0 },
    ],
    [stats],
  );

  async function login(e: FormEvent) {
    e.preventDefault();
    setLoading(true);
    setError(null);
    try {
      const response = await api.post('/auth/login', { email, password });
      const data = extractData<{ token: string }>(response);
      localStorage.setItem(TOKEN_KEY, data.token);
      setLocalToken(data.token);
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Login failed');
    } finally {
      setLoading(false);
    }
  }

  function logout() {
    localStorage.removeItem(TOKEN_KEY);
    setLocalToken(null);
    setStats(null);
    setStations([]);
    setSalesPoints([]);
    setBikes([]);
    setRentals([]);
    setUsers([]);
    setView('dashboard');
    setCreditTarget(null);
  }

  async function loadAll() {
    try {
      const [statsRes, stationsRes, salesPointsRes, bikesRes, rentalsRes, usersRes] = await Promise.all([
        api.get('/admin/dashboard'),
        api.get('/admin/stations'),
        api.get('/admin/sales-points'),
        api.get('/admin/bikes'),
        api.get('/admin/rentals'),
        api.get('/admin/users'),
      ]);

      setStats(extractData<DashboardStats>(statsRes));
      setStations(extractData<Station[]>(stationsRes));
      setSalesPoints(extractData<SalesPoint[]>(salesPointsRes));
      setBikes(extractData<Bike[]>(bikesRes));
      setRentals(extractData<Rental[]>(rentalsRes));
      setUsers(extractData<User[]>(usersRes));
      setError(null);
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to load admin data');
    }
  }

  async function createStation(e: FormEvent) {
    e.preventDefault();
    try {
      await api.post('/admin/stations', {
        name: stationForm.name,
        address: stationForm.address,
        latitude: Number(stationForm.latitude),
        longitude: Number(stationForm.longitude),
        capacity: Number(stationForm.capacity),
      });
      setStationForm({ name: '', address: '', latitude: '', longitude: '', capacity: '10' });
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to create station');
    }
  }

  async function editStation(station: Station) {
    const name = window.prompt('Station name', station.name) ?? station.name;
    const address = window.prompt('Address', station.address ?? '') ?? station.address ?? '';
    const latitude = window.prompt('Latitude', String(station.latitude)) ?? String(station.latitude);
    const longitude = window.prompt('Longitude', String(station.longitude)) ?? String(station.longitude);
    const capacity = window.prompt('Capacity', String(station.capacity)) ?? String(station.capacity);

    try {
      await api.put(`/admin/stations/${station.stationId}`, {
        name,
        address,
        latitude: Number(latitude),
        longitude: Number(longitude),
        capacity: Number(capacity),
      });
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to update station');
    }
  }

  async function removeStation(stationId: number) {
    if (!window.confirm('Delete this station?')) return;
    try {
      await api.delete(`/admin/stations/${stationId}`);
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to delete station');
    }
  }

  async function createSalesPoint(e: FormEvent) {
    e.preventDefault();
    try {
      await api.post('/admin/sales-points', {
        name: salesPointForm.name,
        address: salesPointForm.address,
        latitude: Number(salesPointForm.latitude),
        longitude: Number(salesPointForm.longitude),
        isActive: salesPointForm.isActive,
      });
      setSalesPointForm({ name: '', address: '', latitude: '', longitude: '', isActive: true });
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to create sales point');
    }
  }

  async function editSalesPoint(point: SalesPoint) {
    const name = window.prompt('Vendor name', point.name) ?? point.name;
    const address = window.prompt('Address', point.address ?? '') ?? point.address ?? '';
    const latitude = window.prompt('Latitude', String(point.latitude)) ?? String(point.latitude);
    const longitude = window.prompt('Longitude', String(point.longitude)) ?? String(point.longitude);
    const isActive = window.confirm('Keep this vendor active?');

    try {
      await api.put(`/admin/sales-points/${point.salesPointId}`, {
        name,
        address,
        latitude: Number(latitude),
        longitude: Number(longitude),
        isActive,
      });
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to update sales point');
    }
  }

  async function removeSalesPoint(salesPointId: number) {
    if (!window.confirm('Delete this sales point?')) return;
    try {
      await api.delete(`/admin/sales-points/${salesPointId}`);
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to delete sales point');
    }
  }

  async function createBike(e: FormEvent) {
    e.preventDefault();
    try {
      await api.post('/admin/bikes', {
        model: bikeForm.model,
        serialNumber: bikeForm.serialNumber,
        currentStationId: bikeForm.currentStationId ? Number(bikeForm.currentStationId) : null,
        batteryLevel: Number(bikeForm.batteryLevel),
        status: bikeForm.status,
      });
      setBikeForm({ model: '', serialNumber: '', currentStationId: '', batteryLevel: '100', status: 'available' });
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to create bike');
    }
  }

  async function editBike(bike: Bike) {
    const model = window.prompt('Bike model', bike.model ?? '') ?? bike.model ?? '';
    const serialNumber = window.prompt('Serial number', bike.serialNumber) ?? bike.serialNumber;
    const status = window.prompt('Status (available/in_use/maintenance)', bike.status) ?? bike.status;
    const batteryLevel = window.prompt('Battery level', String(bike.batteryLevel ?? 100)) ?? String(bike.batteryLevel ?? 100);
    const stationText = window.prompt('Current station id (blank for none)', bike.stationName ? '' : '') ?? '';

    try {
      await api.put(`/admin/bikes/${bike.bikeId}`, {
        model,
        serialNumber,
        status,
        batteryLevel: Number(batteryLevel),
        currentStationId: stationText.trim() ? Number(stationText) : null,
      });
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to update bike');
    }
  }

  async function removeBike(bikeId: number) {
    if (!window.confirm('Delete this bike?')) return;
    try {
      await api.delete(`/admin/bikes/${bikeId}`);
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to delete bike');
    }
  }

  function openCreditModal(user: User) {
    setCreditTarget(user);
    setCreditPoints('50');
    setCreditReason('Admin credit');
  }

  async function submitCreditPoints() {
    if (!creditTarget) return;

    const points = Number(creditPoints);
    if (!Number.isFinite(points) || points <= 0) {
      setError('Points must be greater than 0');
      return;
    }

    try {
      await api.post(`/admin/users/${creditTarget.userId}/points`, {
        points,
        reason: creditReason,
      });
      setCreditTarget(null);
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to add points');
    }
  }

  async function approveUser(user: User) {
    try {
      await api.post(`/admin/users/${user.userId}/verification/decision`, { approved: true, reason: 'Accepted by admin' });
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to verify user');
    }
  }

  async function rejectUser(user: User) {
    const reason = window.prompt('Rejection reason (optional)') ?? '';
    try {
      await api.post(`/admin/users/${user.userId}/verification/decision`, { approved: false, reason });
      await loadAll();
    } catch (err: any) {
      setError(err?.response?.data?.message || 'Failed to reject user');
    }
  }

  function viewVerificationDocument(user: User) {
    if (!user.verificationDocument) {
      setError('No uploaded ID document is available for this user');
      return;
    }

    window.open(user.verificationDocument, '_blank', 'noopener,noreferrer');
  }

  if (!token) {
    return (
      <main className="auth-wrap">
        <form className="auth-card" onSubmit={login}>
          <h1><img src="/gobike_logo.png" alt="GoBike Admin" className="admin-logo" /></h1>
          <p>Sign in with your admin account</p>
          <label>
            Email
            <input value={email} onChange={(e) => setEmail(e.target.value)} type="email" required />
          </label>
          <label>
            Password
            <input value={password} onChange={(e) => setPassword(e.target.value)} type="password" required />
          </label>
          {error ? <div className="error">{error}</div> : null}
          <button disabled={loading} type="submit">
            {loading ? 'Signing in...' : 'Sign In'}
          </button>
        </form>
      </main>
    );
  }

  return (
    <main className="layout">
      <aside className="sidebar">
        <h2><img src="/gobike_logo.png" alt="GoBike" className="sidebar-logo" /></h2>
        <button onClick={() => setView('dashboard')}>Dashboard</button>
        <button onClick={() => setView('stations')}>Stations</button>
        <button onClick={() => setView('sales-points')}>Points de vente</button>
        <button onClick={() => setView('bikes')}>Bikes</button>
        <button onClick={() => setView('rentals')}>Rentals</button>
        <button onClick={() => setView('users')}>Users</button>
        <button onClick={loadAll}>Refresh</button>
        <button className="danger" onClick={logout}>
          Logout
        </button>
      </aside>

      <section className="content">
        {error ? <div className="error">{error}</div> : null}

        {view === 'dashboard' ? (
          <div className="cards">
            {cards.map((card) => (
              <article key={card.label} className="card">
                <h3>{card.label}</h3>
                <p>{card.value}</p>
              </article>
            ))}
          </div>
        ) : null}

        {view === 'stations' ? (
          <div>
            <form className="toolbar" onSubmit={createStation}>
              <input value={stationForm.name} onChange={(e) => setStationForm((prev) => ({ ...prev, name: e.target.value }))} placeholder="Station name" required />
              <input value={stationForm.address} onChange={(e) => setStationForm((prev) => ({ ...prev, address: e.target.value }))} placeholder="Address" />
              <input value={stationForm.latitude} onChange={(e) => setStationForm((prev) => ({ ...prev, latitude: e.target.value }))} placeholder="Latitude" required />
              <input value={stationForm.longitude} onChange={(e) => setStationForm((prev) => ({ ...prev, longitude: e.target.value }))} placeholder="Longitude" required />
              <input value={stationForm.capacity} onChange={(e) => setStationForm((prev) => ({ ...prev, capacity: e.target.value }))} placeholder="Capacity" required />
              <button type="submit">Create Station</button>
            </form>
            <table>
              <thead>
                <tr>
                  <th>ID</th>
                  <th>Name</th>
                  <th>Address</th>
                  <th>Lat/Lon</th>
                  <th>Capacity</th>
                  <th>Available</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {stations.map((station) => (
                  <tr key={station.stationId}>
                    <td>{station.stationId}</td>
                    <td>{station.name}</td>
                    <td>{station.address ?? '-'}</td>
                    <td>{station.latitude}, {station.longitude}</td>
                    <td>{station.capacity}</td>
                    <td>{station.availableBikes}</td>
                    <td className="row-actions">
                      <button onClick={() => void editStation(station)}>Edit</button>
                      <button className="danger" onClick={() => void removeStation(station.stationId)}>Delete</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {view === 'sales-points' ? (
          <div className="stacked-page">
            <form className="toolbar" onSubmit={createSalesPoint}>
              <input value={salesPointForm.name} onChange={(e) => setSalesPointForm((prev) => ({ ...prev, name: e.target.value }))} placeholder="Vendor name" required />
              <input value={salesPointForm.address} onChange={(e) => setSalesPointForm((prev) => ({ ...prev, address: e.target.value }))} placeholder="Address" />
              <input value={salesPointForm.latitude} onChange={(e) => setSalesPointForm((prev) => ({ ...prev, latitude: e.target.value }))} placeholder="Latitude" required />
              <input value={salesPointForm.longitude} onChange={(e) => setSalesPointForm((prev) => ({ ...prev, longitude: e.target.value }))} placeholder="Longitude" required />
              <label className="toolbar-toggle">
                <input type="checkbox" checked={salesPointForm.isActive} onChange={(e) => setSalesPointForm((prev) => ({ ...prev, isActive: e.target.checked }))} />
                Active
              </label>
              <button type="submit">Create Vendor</button>
            </form>

            <div className="map-card">
              <MapContainer center={[36.75, 3.05]} zoom={11.5} scrollWheelZoom className="map-view">
                <TileLayer url="https://tile.openstreetmap.org/{z}/{x}/{y}.png" />
                {stations.map((station) => (
                  <CircleMarker key={`station-${station.stationId}`} center={[station.latitude, station.longitude]} pathOptions={{ color: '#0f766e', fillColor: '#0f766e', fillOpacity: 0.9 }} radius={10}>
                    <Popup>
                      <strong>{station.name}</strong>
                      <br />
                      {station.address ?? 'Station'}
                    </Popup>
                  </CircleMarker>
                ))}
                {salesPoints.map((point) => (
                  <CircleMarker key={`sales-${point.salesPointId}`} center={[point.latitude, point.longitude]} pathOptions={{ color: '#f97316', fillColor: '#f97316', fillOpacity: 0.9 }} radius={9}>
                    <Popup>
                      <strong>{point.name}</strong>
                      <br />
                      {point.address ?? 'Vendor'}
                    </Popup>
                  </CircleMarker>
                ))}
              </MapContainer>
            </div>

            <table>
              <thead>
                <tr>
                  <th>ID</th>
                  <th>Name</th>
                  <th>Address</th>
                  <th>Lat/Lon</th>
                  <th>Status</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {salesPoints.map((point) => (
                  <tr key={point.salesPointId}>
                    <td>{point.salesPointId}</td>
                    <td>{point.name}</td>
                    <td>{point.address ?? '-'}</td>
                    <td>{point.latitude}, {point.longitude}</td>
                    <td>{point.isActive ? 'active' : 'inactive'}</td>
                    <td className="row-actions">
                      <button onClick={() => void editSalesPoint(point)}>Edit</button>
                      <button className="danger" onClick={() => void removeSalesPoint(point.salesPointId)}>Delete</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {view === 'bikes' ? (
          <div>
            <form className="toolbar" onSubmit={createBike}>
              <input value={bikeForm.model} onChange={(e) => setBikeForm((prev) => ({ ...prev, model: e.target.value }))} placeholder="Model" />
              <input value={bikeForm.serialNumber} onChange={(e) => setBikeForm((prev) => ({ ...prev, serialNumber: e.target.value }))} placeholder="Serial number" required />
              <select value={bikeForm.currentStationId} onChange={(e) => setBikeForm((prev) => ({ ...prev, currentStationId: e.target.value }))}>
                <option value="">No station</option>
                {stations.map((station) => (
                  <option key={station.stationId} value={station.stationId}>{station.name}</option>
                ))}
              </select>
              <input value={bikeForm.batteryLevel} onChange={(e) => setBikeForm((prev) => ({ ...prev, batteryLevel: e.target.value }))} placeholder="Battery" required />
              <select value={bikeForm.status} onChange={(e) => setBikeForm((prev) => ({ ...prev, status: e.target.value }))}>
                <option value="available">available</option>
                <option value="in_use">in_use</option>
                <option value="maintenance">maintenance</option>
              </select>
              <button type="submit">Create Bike</button>
            </form>
            <table>
              <thead>
                <tr>
                  <th>ID</th>
                  <th>Model</th>
                  <th>Serial</th>
                  <th>Station</th>
                  <th>Status</th>
                  <th>Battery</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {bikes.map((bike) => (
                  <tr key={bike.bikeId}>
                    <td>{bike.bikeId}</td>
                    <td>{bike.model}</td>
                    <td>{bike.serialNumber}</td>
                    <td>{bike.stationName ?? 'On ride'}</td>
                    <td>{bike.status}</td>
                    <td>{bike.batteryLevel ?? '-'}</td>
                    <td className="row-actions">
                      <button onClick={() => void editBike(bike)}>Edit</button>
                      <button className="danger" onClick={() => void removeBike(bike.bikeId)}>Delete</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {view === 'rentals' ? (
          <table>
            <thead>
              <tr>
                <th>ID</th>
                <th>User</th>
                <th>Bike</th>
                <th>From</th>
                <th>To</th>
                <th>Status</th>
              </tr>
            </thead>
            <tbody>
              {rentals.map((rental) => (
                <tr key={rental.rentalId}>
                  <td>{rental.rentalId}</td>
                  <td>{rental.userName}</td>
                  <td>{rental.bikeModel}</td>
                  <td>{rental.startStationName ?? '-'}</td>
                  <td>{rental.endStationName ?? '-'}</td>
                  <td>{rental.status}</td>
                </tr>
              ))}
            </tbody>
          </table>
        ) : null}

        {view === 'users' ? (
          <div>
            <div className="toolbar">
              <label>
                Show:
                <select value={userFilter} onChange={(e) => setUserFilter(e.target.value as any)}>
                  <option value="all">All users</option>
                  <option value="pending">Pending verification</option>
                </select>
              </label>
            </div>
            <table>
            <thead>
              <tr>
                <th>ID</th>
                <th>Name</th>
                <th>Email</th>
                <th>Type</th>
                <th>Verified</th>
                <th>Points</th>
                <th>Actions</th>
              </tr>
            </thead>
              <tbody>
              {users
                .filter((u) => (userFilter === 'pending' ? u.verificationStatus === 'pending' : true))
                .map((user) => (
                <tr key={user.userId}>
                  <td>{user.userId}</td>
                  <td>{user.name}</td>
                  <td>{user.email}</td>
                  <td>{user.userType}</td>
                  <td>{String(user.isVerified)}</td>
                  <td>{user.pointBalance}</td>
                  <td className="row-actions">
                    <button type="button" onClick={() => openCreditModal(user)}>Add Points</button>
                    <button type="button" onClick={() => void viewVerificationDocument(user)} disabled={!user.verificationDocument}>View ID</button>
                    {!user.isVerified && user.userType === 'user' ? (
                      <span>
                        <button type="button" onClick={() => void approveUser(user)}>Approve</button>
                        <button type="button" onClick={() => void rejectUser(user)}>Reject</button>
                      </span>
                    ) : null}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        ) : null}
      </section>

      {creditTarget ? (
        <div className="modal-backdrop" onClick={() => setCreditTarget(null)}>
          <div className="modal-card" onClick={(event) => event.stopPropagation()}>
            <h3>Add Points</h3>
            <p>
              Credit points to <strong>{creditTarget.name}</strong> ({creditTarget.email})
            </p>
            <label>
              Points
              <input value={creditPoints} onChange={(event) => setCreditPoints(event.target.value)} type="number" min="1" step="1" />
            </label>
            <label>
              Reason
              <input value={creditReason} onChange={(event) => setCreditReason(event.target.value)} type="text" placeholder="Admin credit" />
            </label>
            <div className="modal-actions">
              <button type="button" className="secondary" onClick={() => setCreditTarget(null)}>
                Cancel
              </button>
              <button type="button" onClick={() => void submitCreditPoints()}>
                Save Points
              </button>
            </div>
          </div>
        </div>
      ) : null}
    </main>
  );
}
