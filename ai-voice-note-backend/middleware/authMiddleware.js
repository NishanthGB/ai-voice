// Device ID authentication middleware
// Extract device ID from headers and attach to request
exports.authenticate = (req, res, next) => {
  // Get device ID from header or query parameter
  const deviceId = req.headers['x-device-id'] || req.query.deviceId;
  
  // In development mode, allow requests without device ID for testing
  if (!deviceId && process.env.NODE_ENV === 'development') {
    console.warn('Warning: No device ID provided - using test-device-id for development');
    req.deviceId = 'test-device-id';
    req.userId = 'test-device-id'; // Backward compatibility
    return next();
  }
  
  if (!deviceId) {
    return res.status(401).json({ 
      error: 'Unauthorized: Device ID required',
      message: 'Please provide x-device-id header'
    });
  }
  
  // Attach device ID to request for use in controllers
  req.deviceId = deviceId;
  req.userId = deviceId; // Use device ID as user identifier
  
  next();
};
