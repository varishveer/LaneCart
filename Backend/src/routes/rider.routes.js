const express = require('express');
const jwt = require('jsonwebtoken');
const Rider = require('../models/Rider');
const AppError = require('../utils/AppError');
const env = require('../config/env');
const {
  registerRider,
  loginRider,
  getRiderMe,
} = require('../controllers/rider.controller');
const {
  getRiderCartOrders,
  patchRiderCartOrderDelivered,
} = require('../controllers/cartOrderRider.controller');

const router = express.Router();

async function requireRiderSession(req, res, next) {
  try {
    const header = req.headers.authorization || '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : '';
    if (!token) {
      throw new AppError('Authentication required', 401);
    }

    let payload;
    try {
      payload = jwt.verify(token, env.jwtSecret);
    } catch (_) {
      throw new AppError('Invalid or expired token', 401);
    }

    if (payload.role !== 'rider') {
      throw new AppError('Rider access only', 403);
    }

    const rider = await Rider.findById(payload.sub);
    if (!rider) {
      throw new AppError('Rider not found', 401);
    }
    if (rider.status === 'rejected' || rider.status === 'suspended') {
      throw new AppError('Your account is not active', 403);
    }

    req.riderId = rider._id.toString();
    req.rider = rider;
    next();
  } catch (error) {
    next(error);
  }
}

router.post('/register', registerRider);
router.post('/login', loginRider);
router.get('/me', requireRiderSession, getRiderMe);
router.get('/cart-orders', requireRiderSession, getRiderCartOrders);
router.patch(
  '/cart-orders/:id/delivered',
  requireRiderSession,
  patchRiderCartOrderDelivered
);

module.exports = router;
