const jwt = require('jsonwebtoken');

/**
 * POST /session
 * Request body: { userId?: string, deviceId?: string }
 * Response: { token, expiresIn }
 *
 * Notes:
 * - This endpoint issues short-lived JWTs signed with SESSION_SECRET.
 * - In production, validate the requesting user/device (e.g., Firebase ID token)
 *   before issuing a token. This implementation keeps it lightweight and
 *   non-invasive; production validation can be added in later.
 */
exports.createSession = async (req, res) => {
  const { userId, deviceId } = req.body || {};

  // Use SESSION_SECRET if provided; fall back to a development secret so
  // local testing can issue tokens without requiring production secrets.
  const secret = process.env.SESSION_SECRET || 'dev-session-secret';
  if (!process.env.SESSION_SECRET && process.env.NODE_ENV !== 'production') {
    console.warn('Warning: SESSION_SECRET not set — using a development fallback. Do NOT use in production.');
  }

  // Minimal validation: require at least one identifier
  if (!userId && !deviceId) {
    return res.status(400).json({ error: 'Missing userId or deviceId in request body' });
  }

  const subject = userId || deviceId;
  const payload = { sub: subject };

  try {
    const token = jwt.sign(payload, secret, { expiresIn: '15m' });
    return res.json({ token, expiresIn: 15 * 60 });
  } catch (err) {
    return res.status(500).json({ error: 'Failed to issue token' });
  }
};
