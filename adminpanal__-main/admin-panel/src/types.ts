export type DashboardStats = {
  totalUsers: number;
  totalStations: number;
  totalBikes: number;
  availableBikes: number;
  activeRentals: number;
};

export type Station = {
  stationId: number;
  name: string;
  address: string | null;
  latitude: number;
  longitude: number;
  capacity: number;
  availableBikes: number;
};

export type SalesPoint = {
  salesPointId: number;
  name: string;
  address: string | null;
  latitude: number;
  longitude: number;
  isActive: boolean;
};

export type Bike = {
  bikeId: number;
  model: string;
  serialNumber: string;
  stationName: string | null;
  status: string;
  batteryLevel: number | null;
};

export type Rental = {
  rentalId: number;
  userName: string;
  bikeModel: string;
  startStationName: string | null;
  endStationName: string | null;
  status: string;
  startTime: string;
  endTime: string | null;
};

export type User = {
  userId: number;
  name: string;
  email: string;
  userType: string;
  isVerified: boolean;
  pointBalance: number;
  verificationStatus?: string | null;
  verificationDocument?: string | null;
  isActive: boolean;
};
