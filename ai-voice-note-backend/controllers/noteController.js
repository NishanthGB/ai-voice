const { db } = require('../config/firebaseConfig');
const { logger } = require('../utils/logger');

exports.saveNote = async (req, res, next) => {
  try {
    // Get deviceId from authenticated request (set by auth middleware)
    const deviceId = req.deviceId || req.userId;
    
    // Accept corrected_transcript from frontend if available
    const { title, transcript, corrected_transcript, summary, action_items } = req.body;
    
    // Require title and transcript (or corrected_transcript)
    const finalTranscript = corrected_transcript || transcript;
    if (!title || !finalTranscript) {
      return res.status(400).json({ 
        error: 'Missing required fields',
        required: ['title', 'transcript or corrected_transcript']
      });
    }

    const note = {
      title,
      transcript: transcript || '',
      corrected_transcript: corrected_transcript || '',
      summary: summary || '',
      action_items: action_items || [],
      deviceId,  // Save with device ID
      userId: deviceId,  // Backward compatibility
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString()
    };

    const docRef = await db.collection('notes').add(note);
    logger.info(`Note saved for device: ${deviceId}`);
    
    return res.json({ 
      success: true,
      message: 'Note saved successfully', 
      noteId: docRef.id,
      deviceId
    });
  } catch (err) {
    logger.error('Save note error:', err);
    return next(err);
  }
};

exports.getNotes = async (req, res, next) => {
  try {
    // Get deviceId from authenticated request
    const deviceId = req.deviceId || req.userId;
    
    logger.info(`Fetching notes for device: ${deviceId}`);
    
    const snapshot = await db.collection('notes')
      .where('deviceId', '==', deviceId)
      .orderBy('createdAt', 'desc')
      .get();
      
    const notes = snapshot.docs.map(doc => ({ 
      id: doc.id, 
      ...doc.data() 
    }));
    
    return res.json({
      success: true,
      notes,
      count: notes.length,
      deviceId
    });
  } catch (err) {
    logger.error('Get notes error:', err);
    return next(err);
  }
};

exports.deleteNote = async (req, res, next) => {
  try {
    const noteId = req.params.id;
    const deviceId = req.deviceId || req.userId;
    
    if (!noteId) {
      return res.status(400).json({ error: 'Note ID is required' });
    }
    
    // Verify note belongs to this device
    const noteDoc = await db.collection('notes').doc(noteId).get();
    if (!noteDoc.exists) {
      return res.status(404).json({ error: 'Note not found' });
    }
    
    const noteData = noteDoc.data();
    if (noteData.deviceId !== deviceId && noteData.userId !== deviceId) {
      return res.status(403).json({ 
        error: 'Forbidden: You can only delete your own notes' 
      });
    }
    
    await db.collection('notes').doc(noteId).delete();
    logger.info(`Note ${noteId} deleted by device: ${deviceId}`);
    
    return res.json({ 
      success: true,
      message: 'Note deleted successfully',
      noteId
    });
  } catch (err) {
    logger.error('Delete note error:', err);
    return next(err);
  }
};
