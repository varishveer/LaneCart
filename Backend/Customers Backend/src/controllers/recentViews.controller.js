const {
  getRecentViewsByDevice,
  replaceRecentViews,
  addRecentView,
  clearRecentViews,
} = require('../services/recentViews.service');
const { requireDeviceId } = require('../utils/deviceId');

async function getRecentViews(req, res, next) {
  try {
    const recentViews = await getRecentViewsByDevice(requireDeviceId(req));
    res.json({ success: true, data: { recentViews } });
  } catch (error) {
    next(error);
  }
}

async function putRecentViews(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const recentViews = await replaceRecentViews({
      deviceId,
      items: req.body?.items,
    });
    res.json({ success: true, data: { recentViews } });
  } catch (error) {
    next(error);
  }
}

async function postRecentView(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const recentViews = await addRecentView({
      deviceId,
      item: req.body?.item || req.body,
    });
    res.status(201).json({ success: true, data: { recentViews } });
  } catch (error) {
    next(error);
  }
}

async function deleteRecentViews(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const recentViews = await clearRecentViews(deviceId);
    res.json({ success: true, data: { recentViews } });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getRecentViews,
  putRecentViews,
  postRecentView,
  deleteRecentViews,
};
