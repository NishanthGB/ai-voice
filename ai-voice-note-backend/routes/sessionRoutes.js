const express = require('express');
const router = express.Router();
const { createSession } = require('../controllers/sessionController');

// POST /session - request a short-lived session token
router.post('/', createSession);

module.exports = router;
