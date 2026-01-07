const express = require('express');
const router = express.Router();
const { generateSummary, validateTranscript } = require('../controllers/summaryController');
const { authenticate } = require('../middleware/authMiddleware');

// POST /summary/validate - Check transcript length before processing
router.post('/validate', authenticate, validateTranscript);

// POST /summary - Generate summary
router.post('/', authenticate, generateSummary);

module.exports = router;
