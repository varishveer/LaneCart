const {
  getWishlistByDevice,
  replaceWishlist,
  addWishlistItem,
  removeWishlistItem,
  toggleWishlistItem,
  listAdminWishlists,
} = require('../services/wishlist.service');
const { requireDeviceId } = require('../utils/deviceId');

async function getWishlist(req, res, next) {
  try {
    const wishlist = await getWishlistByDevice(requireDeviceId(req));
    res.json({ success: true, data: { wishlist } });
  } catch (error) {
    next(error);
  }
}

async function putWishlist(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const wishlist = await replaceWishlist({
      deviceId,
      items: req.body?.items,
    });
    res.json({ success: true, data: { wishlist } });
  } catch (error) {
    next(error);
  }
}

async function postWishlistItem(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const wishlist = await addWishlistItem({
      deviceId,
      item: req.body?.item || req.body,
    });
    res.status(201).json({ success: true, data: { wishlist } });
  } catch (error) {
    next(error);
  }
}

async function deleteWishlistItem(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const wishlist = await removeWishlistItem({
      deviceId,
      productId: req.params.productId,
    });
    res.json({ success: true, data: { wishlist } });
  } catch (error) {
    next(error);
  }
}

async function postWishlistToggle(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const result = await toggleWishlistItem({
      deviceId,
      item: req.body?.item || req.body,
    });
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
}

async function getAdminWishlists(req, res, next) {
  try {
    const wishlists = await listAdminWishlists({
      limit: req.query.limit,
    });
    res.json({ success: true, data: { wishlists } });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getWishlist,
  putWishlist,
  postWishlistItem,
  deleteWishlistItem,
  postWishlistToggle,
  getAdminWishlists,
};
