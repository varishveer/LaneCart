const express = require('express');
const { vendorLogin, vendorMe } = require('../controllers/auth.controller');
const { requireVendorSession } = require('../middleware/auth');

const router = express.Router();

router.post('/login', vendorLogin);
router.get('/me', requireVendorSession, vendorMe);

module.exports = router;
