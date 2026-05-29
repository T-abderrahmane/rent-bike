import jwt from 'jsonwebtoken';

const TOKEN_EXPIRES_IN = process.env.TOKEN_EXPIRES_IN || '1d';
const REFRESH_EXPIRES_IN = process.env.REFRESH_EXPIRES_IN || '7d';
const JWT_SECRET = process.env.JWT_SECRET || 'dev-secret-change-me';
const JWT_REFRESH_SECRET = process.env.JWT_REFRESH_SECRET || 'dev-refresh-secret-change-me';

function tokenPayload(user) {
  return {
    userId: user.userId,
    email: user.email,
    userType: user.userType,
    name: user.name,
  };
}

export function signAccessToken(user) {
  return jwt.sign(tokenPayload(user), JWT_SECRET, {
    expiresIn: TOKEN_EXPIRES_IN,
  });
}

export function signRefreshToken(user) {
  return jwt.sign(tokenPayload(user), JWT_REFRESH_SECRET, {
    expiresIn: REFRESH_EXPIRES_IN,
  });
}

export function verifyAccessToken(token) {
  return jwt.verify(token, JWT_SECRET);
}

export function verifyRefreshToken(token) {
  return jwt.verify(token, JWT_REFRESH_SECRET);
}

export function authRequired(req, res, next) {
  const header = req.headers.authorization || '';
  if (!header.startsWith('Bearer ')) {
    return res.status(401).json({ success: false, data: null, message: 'Missing auth token' });
  }

  try {
    req.user = verifyAccessToken(header.slice(7));
    return next();
  } catch {
    return res.status(401).json({ success: false, data: null, message: 'Invalid or expired token' });
  }
}

export function roleRequired(...roles) {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.userType)) {
      return res.status(403).json({ success: false, data: null, message: 'Forbidden' });
    }
    return next();
  };
}
