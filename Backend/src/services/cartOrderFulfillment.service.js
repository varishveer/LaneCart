const CartOrder = require('../models/CartOrder');
const AppError = require('../utils/AppError');

function vendorIdMatches(lineVendorId, vendor) {
  const a = String(lineVendorId || '').trim();
  const b = String(vendor._id || '').trim();
  const shop = String(vendor.shopId || '').trim().toUpperCase();
  if (!a) return false;
  if (a === b) return true;
  if (shop && a.toUpperCase() === shop) return true;
  return false;
}

function filterVendorLines(order, vendor) {
  return (order.items || []).filter((item) => vendorIdMatches(item.vendorId, vendor));
}

/** Stamp shop phone + address on the order when rider offer opens. */
function stampVendorPickupOnOrder(order, vendor) {
  if (!order || !vendor) return;
  order.vendorPhone = String(vendor.mobile || '').trim();
  const addressParts = [
    vendor.shopName,
    vendor.location,
    vendor.market,
  ].filter((part) => String(part || '').trim());
  order.vendorAddress =
    addressParts.join(', ') || order.market || 'Pickup point';
}

function vendorDispatchVisible(order, vendor) {
  const dispatches = order.vendorDispatches || [];
  if (!dispatches.length) {
    return filterVendorLines(order, vendor).length > 0;
  }
  const dispatch = dispatches.find((row) =>
    vendorIdMatches(row.vendorId, vendor)
  );
  if (!dispatch) return false;
  return ['sent', 'acknowledged'].includes(dispatch.status);
}

async function listCartOrdersForVendor(vendor, { status, limit = 50 } = {}) {
  const vendorKey = String(vendor._id || '').trim();
  const shopId = String(vendor.shopId || '').trim().toUpperCase();
  const or = [{ 'items.vendorId': vendorKey }];
  if (shopId) or.push({ 'items.vendorId': shopId });

  const filter = { $or: or };
  if (status) filter.status = String(status).trim();

  const rows = await CartOrder.find(filter)
    .sort({ createdAt: -1 })
    .limit(Math.min(100, Number(limit) || 50));

  return rows
    .filter((row) => vendorDispatchVisible(row, vendor))
    .map((row) => {
      const json = row.toPublicJSON();
      const mine = filterVendorLines(row, vendor);
      return {
        ...json,
        // Vendor only sees / acts on their lines, but status is order-level.
        vendorItems: mine.map((item) => ({
          productId: item.productId || '',
          vendorId: item.vendorId || '',
          shopId: item.shopId || '',
          shopName: item.shopName || 'Shop',
          name: item.name,
          category: item.category || '',
          price: item.price,
          quantity: item.quantity,
          imageUrl: item.imageUrl || null,
          lineTotal: item.lineTotal,
        })),
        vendorItemCount: mine.reduce((n, i) => n + (i.quantity || 0), 0),
        channel: 'customer_cart',
      };
    })
    .filter((row) => (row.vendorItems || []).length > 0);
}

/**
 * Vendor may set: confirming (packing) or out_for_delivery.
 * placed / cancelled stay admin-only; delivered stays rider (or admin).
 */
async function updateCartOrderStatusByVendor({
  vendor,
  orderId,
  status,
}) {
  const allowed = ['confirming', 'out_for_delivery'];
  if (!allowed.includes(status)) {
    throw new AppError(
      'Vendors can only set packing (confirming) or out for delivery',
      400
    );
  }

  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);

  const mine = filterVendorLines(order, vendor);
  if (!mine.length) {
    throw new AppError('This order has no items for your shop', 403);
  }

  if (order.status === 'cancelled' || order.status === 'delivered') {
    throw new AppError('Order is already closed', 400);
  }

  if (status === 'confirming' && !['placed', 'confirming'].includes(order.status)) {
    throw new AppError('Order must be placed before packing starts', 400);
  }

  if (status === 'out_for_delivery') {
    if (!['placed', 'confirming', 'out_for_delivery'].includes(order.status)) {
      throw new AppError('Order is not ready for out for delivery', 400);
    }
  }

  order.status = status;
  order.stampStatus(status, {
    role: 'vendor',
    id: String(vendor._id),
    name: vendor.shopName || vendor.ownerName || 'Vendor',
  });

  if (Array.isArray(order.vendorDispatches) && order.vendorDispatches.length) {
    const dispatch = order.vendorDispatches.find((row) =>
      vendorIdMatches(row.vendorId, vendor)
    );
    if (dispatch && dispatch.status === 'sent') {
      dispatch.status = 'acknowledged';
      dispatch.acknowledgedAt = new Date();
      order.markModified('vendorDispatches');
    }
  }

  // Riders get offers only when vendor marks Out for delivery.
  if (status === 'out_for_delivery' && !order.assignedRiderId) {
    order.deliveryOfferOpen = true;
    stampVendorPickupOnOrder(order, vendor);
  }

  if (status === 'confirming') {
    order.deliveryOfferOpen = false;
  }

  await order.save();
  return order.toPublicJSON();
}

async function listCartOrdersForRider({ status, limit = 50 } = {}) {
  const filter = {};
  if (status) {
    filter.status = String(status).trim();
  } else {
    // Default: ready for pickup/delivery or already delivered today-ish list
    filter.status = { $in: ['out_for_delivery', 'delivered'] };
  }

  const rows = await CartOrder.find(filter)
    .sort({ updatedAt: -1 })
    .limit(Math.min(100, Number(limit) || 50));

  return rows.map((row) => row.toPublicJSON());
}

/**
 * Rider marks delivered. Admin can still do the same via admin API.
 */
async function markCartOrderDeliveredByRider({ rider, orderId }) {
  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);

  if (order.status === 'cancelled') {
    throw new AppError('Cancelled orders cannot be delivered', 400);
  }
  if (order.status === 'delivered') {
    return order.toPublicJSON();
  }
  if (order.status !== 'out_for_delivery') {
    throw new AppError(
      'Order must be out for delivery before marking delivered',
      400
    );
  }

  order.status = 'delivered';
  order.stampStatus('delivered', {
    role: 'rider',
    id: String(rider._id),
    name: rider.fullName || rider.name || 'Rider',
  });
  await order.save();
  return order.toPublicJSON();
}

module.exports = {
  listCartOrdersForVendor,
  updateCartOrderStatusByVendor,
  listCartOrdersForRider,
  markCartOrderDeliveredByRider,
};
