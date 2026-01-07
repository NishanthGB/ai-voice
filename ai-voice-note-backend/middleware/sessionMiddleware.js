const jwt = require('jsonwebtoken');

exports.validateSession = (req, res, next) => {
  const auth = req.headers.authorization || req.headers['x-session-token'];
  if (!auth) return res.status(401).json({ error: 'Missing auth token' });

  // Accept either 'Bearer <token>' or raw token in x-session-token
  const token = auth.startsWith('Bearer ') ? auth.replace(/^Bearer\s+/i, '') : auth;

  // Use same fallback as session issuance to allow local testing
  const secret = process.env.SESSION_SECRET || 'dev-session-secret';
  if (!process.env.SESSION_SECRET && process.env.NODE_ENV !== 'production') {
    console.warn('Warning: SESSION_SECRET not set — using development fallback for token validation.');
  }

  try {
    const decoded = jwt.verify(token, secret);
    req.session = decoded;
    next();
  } catch (e) {
    return res.status(401).json({ error: 'Invalid or expired session token' });
  }
};
