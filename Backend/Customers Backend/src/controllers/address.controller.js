const {
  getAddressesByDevice,
  replaceAddresses,
  upsertAddress,
  deleteAddress,
  setDefaultAddress,
  listAdminAddresses,
} = require('../services/address.service');
const { requireDeviceId } = require('../utils/deviceId');

async function getAddresses(req, res, next) {
  try {
    const data = await getAddressesByDevice(requireDeviceId(req));
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function putAddresses(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const data = await replaceAddresses({
      deviceId,
      addresses: req.body?.addresses,
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function postAddress(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const data = await upsertAddress({
      deviceId,
      address: req.body?.address || req.body,
    });
    res.status(201).json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function patchDefaultAddress(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const data = await setDefaultAddress({
      deviceId,
      addressId: req.params.addressId,
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function removeAddress(req, res, next) {
  try {
    const deviceId = requireDeviceId(req);
    const data = await deleteAddress({
      deviceId,
      addressId: req.params.addressId,
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function getAdminAddresses(req, res, next) {
  try {
    const addresses = await listAdminAddresses({ limit: req.query.limit });
    res.json({ success: true, data: { addresses } });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAddresses,
  putAddresses,
  postAddress,
  patchDefaultAddress,
  removeAddress,
  getAdminAddresses,
};
