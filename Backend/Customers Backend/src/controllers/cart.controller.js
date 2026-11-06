const {
  getCartByDevice,
  replaceCart,
  addCartItem,
  updateCartItemQuantity,
  removeCartItem,
  clearCart,
  checkoutCart,
  listCartOrdersByDevice,
  quoteCheckoutForDevice,
} = require('../services/cart.service');
const AppError = require('../utils/AppError');

function requireDeviceId(req) {
  const deviceId =
    req.query?.deviceId?.toString() ||
    req.body?.deviceId?.toString() ||
    req.headers['x-device-id']?.toString();
  if (!deviceId || deviceId.trim().length < 8) {
    throw new AppError('deviceId is required', 400);
  }
  return deviceId.trim();
}

async function getCart(req, res, next) {
  try {
    const cart = await getCartByDevice(requireDeviceId(req));
    res.json({ success: true, data: { cart } });
  } catch (error) {
    next(error);
  }
}

async function putCart(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const cart = await replaceCart({
      deviceId,
      items: req.body?.items,
      customerName: req.body?.customerName,
      customerMobile: req.body?.customerMobile,
      market: req.body?.market,
    });
    res.json({ success: true, data: { cart } });
  } catch (error) {
    next(error);
  }
}

async function postCartItem(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const cart = await addCartItem({
      deviceId,
      item: req.body?.item || req.body,
    });
    res.status(201).json({ success: true, data: { cart } });
  } catch (error) {
    next(error);
  }
}

async function patchCartItem(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const cart = await updateCartItemQuantity({
      deviceId,
      productId: req.params.productId,
      quantity: req.body?.quantity,
    });
    res.json({ success: true, data: { cart } });
  } catch (error) {
    next(error);
  }
}

async function deleteCartItem(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const cart = await removeCartItem({
      deviceId,
      productId: req.params.productId,
    });
    res.json({ success: true, data: { cart } });
  } catch (error) {
    next(error);
  }
}

async function deleteCart(req, res, next) {
  try {
    const cart = await clearCart(requireDeviceId(req));
    res.json({ success: true, data: { cart } });
  } catch (error) {
    next(error);
  }
}

async function postCheckout(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const result = await checkoutCart({
      deviceId,
      customerName: req.body?.customerName,
      customerMobile: req.body?.customerMobile,
      market: req.body?.market,
      note: req.body?.note,
      paymentMethod: req.body?.paymentMethod,
      paymentStatus: req.body?.paymentStatus,
      paymentDetail: req.body?.paymentDetail,
      paymentTransactionId: req.body?.paymentTransactionId,
      deliveryAddress: req.body?.deliveryAddress,
      platformFee: req.body?.platformFee,
      otherCharges: req.body?.otherCharges,
      couponCode: req.body?.couponCode,
    });
    res.status(201).json({
      success: true,
      message: 'Order placed',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function getCheckoutQuote(req, res, next) {
  try {
    const quote = await quoteCheckoutForDevice(
      requireDeviceId(req),
      null,
      req.query?.couponCode || req.body?.couponCode || ''
    );
    res.json({
      success: true,
      data: {
        quote: {
          subtotal: quote.subtotal,
          platformFee: quote.platformFee,
          otherCharges: quote.otherCharges,
          charges: quote.charges,
          couponCode: quote.couponCode || '',
          couponDiscount: quote.couponDiscount || 0,
          coupon: quote.coupon,
          totalAmount: quote.totalAmount,
          itemCount: quote.itemCount,
          freeDelivery: quote.freeDelivery,
          freeDeliveryMinSubtotal: quote.freeDeliveryMinSubtotal,
          freeDeliveryMinItems: quote.freeDeliveryMinItems,
          deliveryWaivedReason: quote.deliveryWaivedReason,
          freeDeliveryItemsRemaining: quote.freeDeliveryItemsRemaining,
          firstOrdersFreeRemaining: quote.firstOrdersFreeRemaining,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getCustomerCartOrders(req, res, next) {
  try {
    const orders = await listCartOrdersByDevice(requireDeviceId(req));
    res.json({ success: true, data: { orders } });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getCart,
  putCart,
  postCartItem,
  patchCartItem,
  deleteCartItem,
  deleteCart,
  postCheckout,
  getCustomerCartOrders,
  getCheckoutQuote,
};
