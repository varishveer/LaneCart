const {
  registerRider,
  loginRider,
  getRiderById,
  updateRiderProfile,
  changeRiderPassword,
  requestPasswordReset,
} = require('../services/rider.service');
const AppError = require('../utils/AppError');

async function postRegister(req, res, next) {
  try {
    if (!req.file) {
      throw new AppError('UPI QR code image is required', 400);
    }

    const upiQrImageUrl = `/uploads/upi-qr/${req.file.filename}`;
    const data = await registerRider({
      ...(req.body || {}),
      upiQrImageUrl,
    });
    res.status(201).json({
      success: true,
      message: 'Registration submitted. Waiting for admin approval.',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function postLogin(req, res, next) {
  try {
    const data = await loginRider({
      phone: req.body?.phone,
      password: req.body?.password,
    });
    res.json({
      success: true,
      message: 'Login successful',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function postForgotPassword(req, res, next) {
  try {
    const result = await requestPasswordReset({
      phone: req.body?.phone,
    });
    res.status(201).json({
      success: true,
      message: result.alreadyPending
        ? 'A reset request is already pending. Lane Cart will contact you.'
        : 'Password reset requested. Lane Cart will set a new password and inform you.',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function getMe(req, res, next) {
  try {
    const data = await getRiderById(req.riderId);
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function patchMe(req, res, next) {
  try {
    const data = await updateRiderProfile({
      riderId: req.riderId,
      payload: req.body || {},
    });
    res.json({
      success: true,
      message: 'Profile updated',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function postChangePassword(req, res, next) {
  try {
    const data = await changeRiderPassword({
      riderId: req.riderId,
      currentPassword: req.body?.currentPassword ?? req.body?.oldPassword,
      newPassword: req.body?.newPassword,
    });
    res.json({
      success: true,
      message: 'Password changed successfully',
      data,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  postRegister,
  postLogin,
  postForgotPassword,
  getMe,
  patchMe,
  postChangePassword,
};
