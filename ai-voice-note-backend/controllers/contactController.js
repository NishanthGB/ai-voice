const { db } = require('../config/firebaseConfig');
const { logger } = require('../utils/logger');

exports.submitContact = async (req, res, next) => {
  try {
    // Get deviceId from authenticated request
    const deviceId = req.deviceId || req.userId;
    
    const { email, carbonCopy, subject, description } = req.body;
    if (!email || !subject || !description) {
      return res.status(400).json({ 
        error: 'Missing required fields',
        required: ['email', 'subject', 'description']
      });
    }

    const contact = {
      email,
      carbonCopy: carbonCopy || '',
      subject,
      description,
      deviceId,
      userId: deviceId,  // Backward compatibility
      createdAt: new Date().toISOString(),
    };

    const docRef = await db.collection('contacts').add(contact);
    logger.info(`Contact submitted by device: ${deviceId}`);
    
    return res.json({ 
      success: true,
      message: 'Contact submitted successfully', 
      contactId: docRef.id,
      deviceId
    });
  } catch (err) {
    logger.error('Contact submit error:', err);
    return next(err);
  }
};
