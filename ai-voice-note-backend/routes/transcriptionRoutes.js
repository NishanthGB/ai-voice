const express = require('express');
const router = express.Router();
const multer = require('multer');
const { transcribeAudio } = require('../controllers/transcriptionController');
const { authenticate } = require('../middleware/authMiddleware');

const upload = multer({
	dest: 'uploads/',
	limits: { fileSize: 100 * 1024 * 1024 }, // 100 MB
	fileFilter: (req, file, cb) => {
		// Accept audio mime types only
		if (file.mimetype && file.mimetype.startsWith('audio')) {
			cb(null, true);
		} else {
			cb(new Error('Only audio files are allowed'));
		}
	}
});

// POST /upload
// Accept any file field (helps clients that use different field names like 'file').
// Normalize to `req.file` so the controller can continue to expect a single file.
const normalizeSingleFile = (req, res, next) => {
	if (!req.file && req.files && req.files.length > 0) {
		req.file = req.files[0];
	}
	next();
};

router.post('/', authenticate, upload.any(), normalizeSingleFile, transcribeAudio);

module.exports = router;
