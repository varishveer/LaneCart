const SupportMessage = require('../models/SupportMessage');
const AppError = require('../utils/AppError');

async function listSupportMessages(req, res, next) {
  try {
    const status = String(req.query.status || '').toLowerCase();
    const limit = Math.min(200, Math.max(1, Number(req.query.limit) || 100));
    const filter = {};
    if (['open', 'resolved'].includes(status)) {
      filter.status = status;
    }

    const rows = await SupportMessage.find(filter)
      .sort({ createdAt: -1 })
      .limit(limit);

    const [open, resolved] = await Promise.all([
      SupportMessage.countDocuments({ status: 'open' }),
      SupportMessage.countDocuments({ status: 'resolved' }),
    ]);

    res.json({
      success: true,
      data: {
        tickets: rows.map((row) => row.toPublicJSON()),
        total: rows.length,
        stats: {
          showing: rows.length,
          open,
          resolved,
          total: open + resolved,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function updateSupportMessage(req, res, next) {
  try {
    const ticket = await SupportMessage.findById(req.params.id);
    if (!ticket) {
      throw new AppError('Support message not found', 404);
    }

    const status = req.body?.status;
    if (status != null) {
      if (!['open', 'resolved'].includes(String(status))) {
        throw new AppError('Invalid status', 400);
      }
      ticket.status = String(status);
    }

    if (req.body?.adminNote != null) {
      ticket.adminNote = String(req.body.adminNote).trim().slice(0, 1000);
    }

    await ticket.save();

    res.json({
      success: true,
      message: 'Support message updated',
      data: { ticket: ticket.toPublicJSON() },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listSupportMessages,
  updateSupportMessage,
};
