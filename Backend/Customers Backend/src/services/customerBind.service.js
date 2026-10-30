const Cart = require('../models/Cart');
const Wishlist = require('../models/Wishlist');
const CustomerAddresses = require('../models/CustomerAddresses');
const RecentViews = require('../models/RecentViews');
const CartOrder = require('../models/CartOrder');
const PriceRequest = require('../models/PriceRequest');
const Enquiry = require('../models/Enquiry');
const EnquiryOrder = require('../models/EnquiryOrder');
const UpiPaymentRequest = require('../models/UpiPaymentRequest');

function mergeCartItems(targetItems = [], sourceItems = []) {
  const merged = [...targetItems];
  for (const source of sourceItems) {
    const index = merged.findIndex(
      (row) => row.productId === source.productId
    );
    if (index >= 0) {
      const qty = Math.min(
        99,
        Math.max(merged[index].quantity || 1, source.quantity || 1)
      );
      merged[index].quantity = qty;
      merged[index].price = source.price ?? merged[index].price;
      merged[index].name = source.name || merged[index].name;
    } else {
      merged.unshift(source);
    }
  }
  return merged;
}

async function bindCartToCustomer({ customerId, deviceId }) {
  const cid = String(customerId || '').trim();
  const did = String(deviceId || '').trim();
  if (!cid) return;

  let customerCart = await Cart.findOne({ customerId: cid });
  const guestCart = did ? await Cart.findOne({ deviceId: did }) : null;

  if (guestCart && String(guestCart.customerId || '') === cid) {
    return guestCart;
  }

  if (guestCart && !guestCart.customerId) {
    if (customerCart) {
      customerCart.items = mergeCartItems(
        customerCart.items,
        guestCart.items
      );
      customerCart.customerName =
        customerCart.customerName || guestCart.customerName;
      customerCart.customerMobile =
        customerCart.customerMobile || guestCart.customerMobile;
      customerCart.market = customerCart.market || guestCart.market;
      await customerCart.save();
      await Cart.deleteOne({ _id: guestCart._id });
      return customerCart;
    }

    guestCart.customerId = cid;
    await guestCart.save();
    return guestCart;
  }

  if (!customerCart) {
    customerCart = await Cart.create({
      customerId: cid,
      deviceId: did || `cust-${cid}`,
      items: [],
    });
  }

  return customerCart;
}

async function tagDeviceRowsWithCustomer(Model, { customerId, deviceId }) {
  const cid = String(customerId || '').trim();
  const did = String(deviceId || '').trim();
  if (!cid || !did) return;

  await Model.updateMany(
    {
      deviceId: did,
      $or: [
        { customerId: { $exists: false } },
        { customerId: null },
        { customerId: '' },
      ],
    },
    { $set: { customerId: cid } }
  );
}

async function bindCustomerResources({ customerId, deviceId }) {
  await bindCartToCustomer({ customerId, deviceId });
  await tagDeviceRowsWithCustomer(Wishlist, { customerId, deviceId });
  await tagDeviceRowsWithCustomer(CustomerAddresses, { customerId, deviceId });
  await tagDeviceRowsWithCustomer(RecentViews, { customerId, deviceId });
  await tagDeviceRowsWithCustomer(CartOrder, { customerId, deviceId });
  await tagDeviceRowsWithCustomer(PriceRequest, { customerId, deviceId });
  await tagDeviceRowsWithCustomer(Enquiry, { customerId, deviceId });
  await tagDeviceRowsWithCustomer(EnquiryOrder, { customerId, deviceId });
  await tagDeviceRowsWithCustomer(UpiPaymentRequest, { customerId, deviceId });
}

module.exports = {
  bindCustomerResources,
  bindCartToCustomer,
};
