const SupportMessage = require('../models/SupportMessage');
const AppError = require('../utils/AppError');

async function generateTicketNumber() {
  const count = await SupportMessage.countDocuments();
  return `SUP-${String(count + 1).padStart(5, '0')}`;
}

async function createSupportMessage(payload = {}) {
  const message = String(payload.message || '').trim();
  if (message.length < 8) {
    throw new AppError('Message must be at least 8 characters', 400);
  }

  const ticket = await SupportMessage.create({
    ticketNumber: await generateTicketNumber(),
    deviceId: String(payload.deviceId || '').trim().slice(0, 64),
    message: message.slice(0, 2000),
    customerName:
      String(payload.customerName || 'Customer').trim().slice(0, 80) ||
      'Customer',
    customerMobile: String(payload.customerMobile || '').trim().slice(0, 20),
    email: String(payload.email || '').trim().slice(0, 120),
    status: 'open',
    source: 'customer_app',
  });

  return ticket.toPublicJSON();
}

async function listSupportMessages({ status, limit = 50, deviceId } = {}) {
  const filter = {};
  if (status) filter.status = status;
  if (deviceId) filter.deviceId = String(deviceId).trim();
  const rows = await SupportMessage.find(filter)
    .sort({ createdAt: -1 })
    .limit(Math.min(100, Number(limit) || 50));
  return rows.map((row) => row.toPublicJSON());
}

async function listSupportMessagesForDevice({ deviceId, limit = 50 } = {}) {
  const id = String(deviceId || '').trim();
  if (!id) {
    throw new AppError('deviceId is required', 400);
  }
  return listSupportMessages({ deviceId: id, limit });
}

async function updateSupportMessage({ ticketId, status, adminNote }) {
  const ticket = await SupportMessage.findById(ticketId);
  if (!ticket) {
    throw new AppError('Support message not found', 404);
  }
  if (status) {
    if (!['open', 'resolved'].includes(status)) {
      throw new AppError('Invalid status', 400);
    }
    ticket.status = status;
  }
  if (adminNote != null) {
    ticket.adminNote = String(adminNote).trim().slice(0, 1000);
  }
  await ticket.save();
  return ticket.toPublicJSON();
}

module.exports = {
  createSupportMessage,
  listSupportMessages,
  listSupportMessagesForDevice,
  updateSupportMessage,
};
