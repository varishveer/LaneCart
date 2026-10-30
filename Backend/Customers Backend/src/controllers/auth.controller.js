const {
  checkMobile,
  registerAccount,
  loginAccount,
  requestPasswordReset,
  changePassword,
  listPasswordResetRequests,
  completePasswordReset,
  getSessionStatus,
} = require('../services/auth.service');

function deviceIdFrom(req) {
  return (
    req.body?.deviceId?.toString() ||
    req.headers['x-device-id']?.toString() ||
    req.query?.deviceId?.toString() ||
    ''
  );
}

async function postCheckMobile(req, res, next) {
  try {
    const result = await checkMobile(req.body?.mobile);
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
}

async function postRegister(req, res, next) {
  try {
    const account = await registerAccount({
      mobile: req.body?.mobile,
      email: req.body?.email,
      password: req.body?.password,
      name: req.body?.name,
      deviceId: deviceIdFrom(req),
    });
    res.status(201).json({
      success: true,
      message: 'Account created. Please sign in.',
      data: { account },
    });
  } catch (error) {
    next(error);
  }
}

async function postLogin(req, res, next) {
  try {
    const account = await loginAccount({
      mobile: req.body?.mobile,
      password: req.body?.password,
      deviceId: deviceIdFrom(req),
    });
    res.json({
      success: true,
      message: 'Signed in',
      data: { account },
    });
  } catch (error) {
    next(error);
  }
}

async function postForgotPassword(req, res, next) {
  try {
    const result = await requestPasswordReset({
      mobile: req.body?.mobile,
      deviceId: deviceIdFrom(req),
    });
    res.status(201).json({
      success: true,
      message: result.alreadyPending
        ? 'A reset request is already pending with Lane Cart.'
        : 'Password reset requested. Lane Cart will set a new password.',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function postChangePassword(req, res, next) {
  try {
    const account = await changePassword({
      mobile: req.body?.mobile,
      oldPassword: req.body?.oldPassword,
      newPassword: req.body?.newPassword,
      deviceId: deviceIdFrom(req),
    });
    res.json({
      success: true,
      message: 'Password updated',
      data: { account },
    });
  } catch (error) {
    next(error);
  }
}

async function getSession(req, res, next) {
  try {
    const result = await getSessionStatus({
      mobile: req.query?.mobile || req.body?.mobile,
      passwordRevision: req.query?.passwordRevision || req.body?.passwordRevision,
    });
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
}

async function getAdminPasswordResets(req, res, next) {
  try {
    const requests = await listPasswordResetRequests({
      status: req.query?.status,
      limit: req.query?.limit,
    });
    res.json({ success: true, data: { requests } });
  } catch (error) {
    next(error);
  }
}

async function patchAdminPasswordReset(req, res, next) {
  try {
    const reject = req.body?.reject === true || req.body?.status === 'rejected';
    const result = await completePasswordReset({
      requestId: req.params.id,
      newPassword: req.body?.newPassword,
      adminNote: req.body?.adminNote,
      reject,
    });
    res.json({
      success: true,
      message: reject ? 'Reset request rejected' : 'Password reset completed',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  postCheckMobile,
  postRegister,
  postLogin,
  postForgotPassword,
  postChangePassword,
  getSession,
  getAdminPasswordResets,
  patchAdminPasswordReset,
};
