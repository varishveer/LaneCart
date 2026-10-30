const {
  createSupportMessage,
  listSupportMessages,
  listSupportMessagesForDevice,
  updateSupportMessage,
} = require('../services/support.service');

function deviceIdFrom(req) {
  return (
    req.query?.deviceId?.toString() ||
    req.body?.deviceId?.toString() ||
    req.headers['x-device-id']?.toString() ||
    ''
  );
}

async function postSupportMessage(req, res, next) {
  try {
    const ticket = await createSupportMessage({
      ...req.body,
      deviceId: deviceIdFrom(req),
    });
    res.status(201).json({
      success: true,
      message: 'Message received',
      data: { ticket },
    });
  } catch (error) {
    next(error);
  }
}

async function getAdminSupportMessages(req, res, next) {
  try {
    const tickets = await listSupportMessages({
      status: req.query.status?.toString(),
      limit: req.query.limit,
    });
    const open = tickets.filter((t) => t.status === 'open').length;
    const resolved = tickets.filter((t) => t.status === 'resolved').length;
    res.json({
      success: true,
      data: {
        tickets,
        total: tickets.length,
        stats: {
          total: tickets.length,
          open,
          resolved,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getMySupportMessages(req, res, next) {
  try {
    const tickets = await listSupportMessagesForDevice({
      deviceId: deviceIdFrom(req),
      limit: req.query.limit,
    });
    res.json({
      success: true,
      data: { tickets, total: tickets.length },
    });
  } catch (error) {
    next(error);
  }
}

async function patchAdminSupportMessage(req, res, next) {
  try {
    const ticket = await updateSupportMessage({
      ticketId: req.params.id,
      status: req.body?.status,
      adminNote: req.body?.adminNote,
    });
    res.json({
      success: true,
      message: 'Support message updated',
      data: { ticket },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  postSupportMessage,
  getMySupportMessages,
  getAdminSupportMessages,
  patchAdminSupportMessage,
};
